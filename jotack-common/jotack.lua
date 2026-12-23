-- Data and drawing helpers shared by several Jotack styles. It is loaded from the
-- theme.lua file of each style, after its settings.

---------------------------------------------------------------------
-- DATA, refreshed once per second
---------------------------------------------------------------------
local J = jotack

local function read(path)
    local file = io.open(path)
    if not file then return nil end
    local content = file:read('*a')
    file:close()
    return content
end

local function parse(text) return ((conky_parse(text) or ''):match('^%s*(.-)%s*$')) end
local function number(text) return tonumber((parse(text):gsub(',', '.'))) or 0 end

local sensor, battery
for i = 0, 20 do
    local name = (read('/sys/class/hwmon/hwmon' .. i .. '/name') or ''):match('%S+')
    if name == 'coretemp' or name == 'k10temp' or name == 'zenpower' or name == 'cpu_thermal' then
        sensor = '/sys/class/hwmon/hwmon' .. i .. '/temp1_input'
        break
    end
end
for _, name in ipairs({ 'BAT0', 'BAT1', 'BATT' }) do
    local path = '/sys/class/power_supply/' .. name .. '/capacity'
    if read(path) then battery = path break end
end

local mounts = {}
for _, path in ipairs(J.mounts) do
    if (read('/proc/mounts') or ''):find(' ' .. path .. ' ', 1, true) then
        mounts[#mounts + 1] = path
    end
end

-- Sizes that the themes need to calculate their height
J.meter_count = 2 + #mounts + (battery and 1 or 0)
J.system_count = 4

-- Interface of the default route with the lowest metric
local function interface()
    local best, best_metric
    for name, metric in (read('/proc/net/route') or '')
            :gmatch('(%S+)\t00000000\t%x+\t%x+\t%d+\t%d+\t(%d+)') do
        metric = tonumber(metric)
        if not best or metric < best_metric then best, best_metric = name, metric end
    end
    return best
end

J.history = { cpu = {}, memory = {}, up = {}, down = {} }
local function record(name, value)
    local list = J.history[name]
    list[#list + 1] = value
    if #list > 60 then table.remove(list, 1) end
end

local last_second, started
local function refresh()
    local now = os.time()
    if now == last_second then return end
    last_second = now

    J.time, J.weekday, J.date = parse('${time %H:%M}'), parse('${time %A}'), parse('${time %d %B %Y}')
    J.host = parse('${nodename}')
    J.cpu, J.memory = number('${cpu}'), number('${memperc}')
    local value = sensor and tonumber(read(sensor))
    J.temperature = value and ('%d°C'):format(math.floor(value / 1000 + 0.5))

    -- Everything that is a percentage: { kind, label, percent, detail }
    J.meters = {
        { 'cpu', 'CPU', J.cpu, (J.temperature and J.temperature .. '  ' or '') .. parse('${freq_g}') .. ' GHz' },
        { 'memory', 'Memory', J.memory, parse('${mem} / ${memmax}') },
    }
    for _, path in ipairs(mounts) do
        J.meters[#J.meters + 1] = { 'disk', path == '/' and 'Disk' or path,
            number('${fs_used_perc ' .. path .. '}'),
            parse('${fs_used ' .. path .. '} / ${fs_size ' .. path .. '}') }
    end
    if battery then
        J.meters[#J.meters + 1] = { 'battery', 'Battery', tonumber(read(battery)) or 0, '' }
    end

    J.system = {
        { 'Host', J.host },
        { 'Kernel', parse('${kernel}') },
        { 'Uptime', parse('${uptime_short}') },
        { 'Load', parse('${loadavg}') },
    }

    J.top = {}
    for i = 1, J.processes do
        J.top[i] = { parse('${top name ' .. i .. '}'), parse('${top cpu ' .. i .. '}') .. '%' }
    end

    local name = interface()
    J.net = name and {
        name = name,
        address = parse('${addr ' .. name .. '}'),
        down = parse('${downspeed ' .. name .. '}') .. '/s',
        up = parse('${upspeed ' .. name .. '}') .. '/s',
        total_down = parse('${totaldown ' .. name .. '}'),
        total_up = parse('${totalup ' .. name .. '}'),
    }
    -- The first values are not reliable, because conky has nothing to compare with
    if not started then
        started = true
        return
    end
    record('cpu', J.cpu)
    record('memory', J.memory)
    record('down', name and number('${downspeedf ' .. name .. '}') or 0)
    record('up', name and number('${upspeedf ' .. name .. '}') or 0)
end

---------------------------------------------------------------------
-- DRAWING HELPERS
---------------------------------------------------------------------
local cr, extents

local function rgb(hex)
    return math.floor(hex / 65536) / 255, math.floor(hex / 256) % 256 / 255, hex % 256 / 255
end

function J.color(hex, alpha)
    local r, g, b = rgb(hex)
    cairo_set_source_rgba(cr, r, g, b, alpha or 1)
end

-- Vertical gradient. stops: { { position, color, alpha }, ... }
function J.gradient(y1, y2, stops)
    local pattern = cairo_pattern_create_linear(0, y1, 0, y2)
    for _, stop in ipairs(stops) do
        local r, g, b = rgb(stop[2])
        cairo_pattern_add_color_stop_rgba(pattern, stop[1], r, g, b, stop[3] or 1)
    end
    cairo_set_source(cr, pattern)
    cairo_pattern_destroy(pattern)
end

function J.rounded(x, y, w, h, r)
    r = math.min(r, w / 2, h / 2)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x + w - r, y + r, r, -math.pi / 2, 0)
    cairo_arc(cr, x + w - r, y + h - r, r, 0, math.pi / 2)
    cairo_arc(cr, x + r, y + h - r, r, math.pi / 2, math.pi)
    cairo_arc(cr, x + r, y + r, r, math.pi, math.pi * 1.5)
    cairo_close_path(cr)
end

function J.box(x, y, w, h, hex, alpha)
    J.color(hex, alpha)
    cairo_rectangle(cr, x, y, w, h)
    cairo_fill(cr)
end

function J.line(x1, y1, x2, y2, hex, alpha, width)
    J.color(hex, alpha)
    cairo_set_line_width(cr, width or 1)
    cairo_move_to(cr, x1, y1)
    cairo_line_to(cr, x2, y2)
    cairo_stroke(cr)
end

function J.shadow(x, y, w, h, radius, size, alpha)
    for i = size, 1, -1 do
        J.rounded(x - i, y - i + 2, w + 2 * i, h + 2 * i, radius + i)
        J.color(0x000000, alpha)
        cairo_fill(cr)
    end
end

-- Options: align ('center' or 'right'), bold, max (width where it is cut),
-- alpha and glow (color of a soft halo)
function J.text(x, y, str, size, hex, o)
    o = o or {}
    cairo_select_font_face(cr, J.font or J.style.font, CAIRO_FONT_SLANT_NORMAL,
        o.bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
    cairo_set_font_size(cr, size)
    cairo_text_extents(cr, str, extents)
    if o.max and extents.x_advance > o.max then
        while #str > 1 and extents.x_advance > o.max do
            str = str:gsub('[^\128-\191][\128-\191]*$', '')
            cairo_text_extents(cr, str .. '…', extents)
        end
        str = str .. '…'
    end
    local width = extents.x_advance
    if o.align == 'right' then x = x - width end
    if o.align == 'center' then x = x - width / 2 end
    if o.glow then
        cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
        for i = 3, 1, -1 do
            cairo_move_to(cr, x, y)
            cairo_text_path(cr, str)
            J.color(o.glow, 0.13)
            cairo_set_line_width(cr, i * 2.5)
            cairo_stroke(cr)
        end
    end
    J.color(hex, o.alpha)
    cairo_move_to(cr, x, y)
    cairo_show_text(cr, str)
    return width
end

-- Line graph of a list of values, with the newest one at the right
function J.graph(x, y, w, h, values, max, hex, fill, width)
    if #values < 2 then return end
    local step = w / 59
    local first = x + w - (#values - 1) * step
    local function path()
        for i, value in ipairs(values) do
            local px, py = first + (i - 1) * step, y + h - h * math.min(value / max, 1)
            if i == 1 then cairo_move_to(cr, px, py) else cairo_line_to(cr, px, py) end
        end
    end
    if fill and fill > 0 then
        path()
        cairo_line_to(cr, x + w, y + h)
        cairo_line_to(cr, first, y + h)
        cairo_close_path(cr)
        J.color(hex, fill)
        cairo_fill(cr)
    end
    path()
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
    cairo_set_line_width(cr, width or 1.5)
    J.color(hex)
    cairo_stroke(cr)
end

-- Top of a network graph in KiB/s. At least 10, so that idle traffic stays low
function J.peak(values)
    return math.max(10, table.unpack(values))
end

---------------------------------------------------------------------
-- ENTRY POINT
---------------------------------------------------------------------
-- conky makes the Cairo module available after reading conky.conf, so it has
-- to be loaded the first time something is drawn
local cairo_ready
local function load_cairo()
    if cairo_ready == nil then
        cairo_ready = pcall(require, 'cairo')
        pcall(require, 'cairo_xlib')  -- separate module in newer versions
        if not cairo_ready then
            print('jotack: this conky has no Lua Cairo support (in Debian and Ubuntu, install conky-all)')
        end
    end
    return cairo_ready
end

function conky_jotack()
    if not load_cairo() or conky_window == nil or conky_window.width <= 0 then return end

    -- In X11, create a new surface for every frame. The one from conky_surface()
    -- can stay blank in conky 1.27 if the window is resized when starting, so
    -- it is only used in Wayland
    local own = conky_window.display ~= nil and cairo_xlib_surface_create ~= nil
    local surface = not own and conky_surface and conky_surface() or nil
    if own then
        surface = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
            conky_window.visual, conky_window.width, conky_window.height)
    end
    if not surface then return end
    cr = cairo_create(surface)
    J.cr = cr
    extents = extents or cairo_text_extents_t:create()
    refresh()
    J.style.draw(cr)
    cairo_destroy(cr)
    if own then cairo_surface_destroy(surface) end
end
