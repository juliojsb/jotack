-- Drawing code of the Jotack Mac style. The settings are in settings.lua
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')

---------------------------------------------------------------------
-- COLORS AND SIZES
---------------------------------------------------------------------
local WIDTH, MARGIN, GAP, PAD = 320, 8, 12, 16
local ROW = 20

local themes = {
    dark = {
        card = 0x242428, text = 0xf5f5f7, muted = 0x9d9da5, line = 0xffffff, shadow = 0.10,
        red = 0xff453a, orange = 0xff9f0a, green = 0x30d158, blue = 0x0a84ff,
        purple = 0xbf5af2, teal = 0x40c8e0,
    },
    light = {
        card = 0xfbfbfd, text = 0x1d1d1f, muted = 0x6e6e73, line = 0x000000, shadow = 0.05,
        red = 0xe0352b, orange = 0xf08c00, green = 0x28a745, blue = 0x007aff,
        purple = 0xa347d1, teal = 0x1f9fb8,
    },
}
local c = themes[jotack.theme] or themes.dark
local cr, extents

---------------------------------------------------------------------
-- DATA
---------------------------------------------------------------------
local function read(path)
    local file = io.open(path)
    if not file then return nil end
    local content = file:read('*a')
    file:close()
    return content
end

local function parse(text) return conky_parse(text) or '' end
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

local function temperature()
    local value = sensor and tonumber(read(sensor))
    return value and ('%d°C'):format(math.floor(value / 1000 + 0.5))
end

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

local mounts = {}
local function mounted(path)
    return (read('/proc/mounts') or ''):find(' ' .. path .. ' ', 1, true) ~= nil
end
for _, path in ipairs(jotack.mounts) do
    if mounted(path) then mounts[#mounts + 1] = path end
end

local history = { cpu = {}, up = {}, down = {} }
local function record(name, value)
    local list = history[name]
    list[#list + 1] = value
    if #list > 60 then table.remove(list, 1) end
end

---------------------------------------------------------------------
-- DRAWING HELPERS
---------------------------------------------------------------------
local function color(hex, alpha)
    cairo_set_source_rgba(cr, math.floor(hex / 65536) / 255,
        math.floor(hex / 256) % 256 / 255, hex % 256 / 255, alpha or 1)
end

local function rounded(x, y, w, h, r)
    r = math.min(r, w / 2, h / 2)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x + w - r, y + r, r, -math.pi / 2, 0)
    cairo_arc(cr, x + w - r, y + h - r, r, 0, math.pi / 2)
    cairo_arc(cr, x + r, y + h - r, r, math.pi / 2, math.pi)
    cairo_arc(cr, x + r, y + r, r, math.pi, math.pi * 1.5)
    cairo_close_path(cr)
end

-- align: 'left' (default), 'center' or 'right'. max: width where it is cut
local function text(x, y, str, size, hex, align, bold, max)
    cairo_select_font_face(cr, jotack.font, CAIRO_FONT_SLANT_NORMAL,
        bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
    cairo_set_font_size(cr, size)
    cairo_text_extents(cr, str, extents)
    if max and extents.x_advance > max then
        while #str > 1 and extents.x_advance > max do
            str = str:gsub('[^\128-\191][\128-\191]*$', '')
            cairo_text_extents(cr, str .. '…', extents)
        end
        str = str .. '…'
    end
    if align == 'right' then x = x - extents.x_advance end
    if align == 'center' then x = x - extents.x_advance / 2 end
    color(hex or c.text)
    cairo_move_to(cr, x, y)
    cairo_show_text(cr, str)
end

local function card(y, h, radius)
    local x, w = MARGIN, WIDTH - 2 * MARGIN
    for i = 4, 1, -1 do
        rounded(x - i, y - i + 2, w + 2 * i, h + 2 * i, radius + i)
        color(0x000000, c.shadow)
        cairo_fill(cr)
    end
    -- Remove the shadow behind the card, so that it doesn't darken it
    rounded(x, y, w, h, radius)
    cairo_set_operator(cr, CAIRO_OPERATOR_SOURCE)
    color(c.card, jotack.opacity)
    cairo_fill(cr)
    cairo_set_operator(cr, CAIRO_OPERATOR_OVER)
    rounded(x + 0.5, y + 0.5, w - 1, h - 1, radius)
    color(c.line, 0.10)
    cairo_set_line_width(cr, 1)
    cairo_stroke(cr)
end

local function ring(x, y, radius, percent, hex)
    cairo_set_line_width(cr, 6)
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)
    color(hex, 0.20)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y, radius, 0, 2 * math.pi)
    cairo_stroke(cr)
    if percent > 0 then
        color(hex)
        cairo_new_sub_path(cr)
        cairo_arc(cr, x, y, radius, -math.pi / 2,
            -math.pi / 2 + 2 * math.pi * math.min(percent, 100) / 100)
        cairo_stroke(cr)
    end
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_BUTT)
end

local function bar(x, y, w, percent, hex)
    rounded(x, y, w, 6, 3)
    color(c.line, 0.12)
    cairo_fill(cr)
    if percent > 0 then
        rounded(x, y, math.max(6, w * math.min(percent, 100) / 100), 6, 3)
        color(hex)
        cairo_fill(cr)
    end
end

-- Line with a soft fill. The newest value is at the right
local function graph(x, y, w, h, values, max, hex)
    if #values < 2 then return end
    local step = w / 59
    local first = x + w - (#values - 1) * step
    local function path()
        for i, value in ipairs(values) do
            local px, py = first + (i - 1) * step, y + h - h * math.min(value / max, 1)
            if i == 1 then cairo_move_to(cr, px, py) else cairo_line_to(cr, px, py) end
        end
    end
    path()
    cairo_line_to(cr, x + w, y + h)
    cairo_line_to(cr, first, y + h)
    cairo_close_path(cr)
    color(hex, 0.18)
    cairo_fill(cr)
    path()
    cairo_set_line_width(cr, 1.5)
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
    color(hex)
    cairo_stroke(cr)
end

local function separator(y)
    cairo_rectangle(cr, MARGIN + PAD, y, WIDTH - 2 * (MARGIN + PAD), 1)
    color(c.line, 0.10)
    cairo_fill(cr)
end

---------------------------------------------------------------------
-- SECTIONS, shared by both layouts
---------------------------------------------------------------------
local LEFT, RIGHT = MARGIN + PAD, WIDTH - MARGIN - PAD
local INNER = RIGHT - LEFT

local function title(y, str) text(LEFT, y + 13, str, 11, c.muted, 'left', true) end

local function row(y, label, value)
    text(LEFT, y + 14, label, 12, c.muted)
    text(RIGHT, y + 14, value, 12, c.text, 'right', false, INNER - 90)
end

local function network(y, net)
    title(y, 'Network')
    if not net then
        text(LEFT, y + 36, 'Not connected', 12, c.text)
        return
    end
    text(RIGHT, y + 13, net .. '  ' .. parse('${addr ' .. net .. '}'), 11, c.muted, 'right')
    local half = (INNER - PAD) / 2
    for i, item in ipairs({
        { 'down', '↓ ', 'downspeed', 'totaldown', c.blue },
        { 'up', '↑ ', 'upspeed', 'totalup', c.green },
    }) do
        local x = LEFT + (i - 1) * (half + PAD)
        local max = 10  -- KiB/s, so that idle traffic stays low
        for _, value in ipairs(history[item[1]]) do max = math.max(max, value) end
        text(x, y + 36, item[2] .. parse('${' .. item[3] .. ' ' .. net .. '}') .. '/s', 13, c.text, 'left', true)
        text(x + half, y + 36, parse('${' .. item[4] .. ' ' .. net .. '}'), 11, c.muted, 'right')
        graph(x, y + 46, half, 34, history[item[1]], max, item[5])
    end
end
local NETWORK = 80

local function system(y)
    row(y, 'Host', parse('${nodename}'))
    row(y + ROW, 'Kernel', parse('${kernel}'))
    row(y + 2 * ROW, 'Uptime', parse('${uptime_short}'))
    row(y + 3 * ROW, 'Load average', parse('${loadavg}'))
end
local SYSTEM = 4 * ROW

local function processes(y)
    title(y, 'Top processes')
    for i = 1, jotack.processes do
        local name = parse('${top name ' .. i .. '}'):match('^%s*(.-)%s*$')
        local cpu = parse('${top cpu ' .. i .. '}'):match('^%s*(.-)%s*$')
        text(LEFT, y + 14 + i * ROW, name, 12, c.text, 'left', false, INNER - 70)
        text(RIGHT, y + 14 + i * ROW, cpu .. '%', 12, c.muted, 'right')
    end
end
local PROCESSES = 20 + jotack.processes * ROW

---------------------------------------------------------------------
-- LAYOUT: WIDGETS
---------------------------------------------------------------------
local CLOCK, RINGS = 92, 106
local BOX = 2 * PAD - 6  -- vertical padding of a card

local function draw_widgets(net)
    local y = MARGIN

    card(y, CLOCK, 20)
    text(LEFT, y + 27, parse('${time %A}'), 12, c.red, 'left', true)
    text(LEFT - 2, y + 66, tostring(tonumber(parse('${time %d}'))), 40, c.text)
    text(LEFT, y + 82, parse('${time %B %Y}'), 11, c.muted)
    text(RIGHT, y + 62, parse('${time %H:%M}'), 46, c.text, 'right')
    y = y + CLOCK + GAP

    card(y, RINGS, 20)
    local mount = mounts[1] or '/'
    local items = {
        { temperature() or 'CPU', number('${cpu}'), c.blue },
        { 'Memory', number('${memperc}'), c.orange },
        { 'Disk', number('${fs_used_perc ' .. mount .. '}'), c.purple },
        battery and { 'Battery', tonumber(read(battery)) or 0, c.green }
            or { 'Swap', number('${swapperc}'), c.teal },
    }
    for i, item in ipairs(items) do
        local x = LEFT + INNER * (i - 0.5) / 4
        ring(x, y + 43, 23, item[2], item[3])
        text(x, y + 48, ('%d'):format(item[2]), 14, c.text, 'center', true)
        text(x, y + 91, item[1], 11, c.muted, 'center')
    end
    y = y + RINGS + GAP

    card(y, NETWORK + BOX, 20)
    network(y + PAD - 4, net)
    y = y + NETWORK + BOX + GAP

    if jotack.processes > 0 then
        card(y, PROCESSES + BOX, 20)
        processes(y + PAD - 4)
        y = y + PROCESSES + BOX + GAP
    end

    card(y, SYSTEM + BOX, 20)
    system(y + PAD - 3)
end

local function widgets_height()
    local h = CLOCK + RINGS + NETWORK + SYSTEM + 2 * BOX + 3 * GAP
    if jotack.processes > 0 then h = h + PROCESSES + BOX + GAP end
    return h + 2 * MARGIN
end

---------------------------------------------------------------------
-- LAYOUT: WINDOW
---------------------------------------------------------------------
local TITLEBAR, METER, CPU_GRAPH, SPACE = 38, 36, 40, 25

local function meter(y, label, detail, percent, hex)
    text(LEFT, y + 14, label, 12, c.text, 'left', true)
    text(RIGHT, y + 14, detail, 11, c.muted, 'right')
    bar(LEFT, y + 21, INNER, percent, hex)
end

local function draw_window(net)
    local y = MARGIN
    card(y, jotack_height - 2 * MARGIN, 12)
    for i, hex in ipairs({ 0xff5f57, 0xfebc2e, 0x28c840 }) do
        cairo_new_sub_path(cr)
        cairo_arc(cr, MARGIN + 18 + (i - 1) * 20, y + TITLEBAR / 2, 6, 0, 2 * math.pi)
        color(hex)
        cairo_fill(cr)
    end
    text(WIDTH / 2, y + 24, parse('${nodename}'), 13, c.text, 'center', true, 150)
    text(RIGHT, y + 24, parse('${time %H:%M}'), 13, c.muted, 'right')
    cairo_rectangle(cr, MARGIN, y + TITLEBAR, WIDTH - 2 * MARGIN, 1)
    color(c.line, 0.10)
    cairo_fill(cr)
    y = y + TITLEBAR + 10

    local cpu, temp = number('${cpu}'), temperature()
    meter(y, 'CPU', (temp and temp .. '   ' or '') .. ('%d%%'):format(cpu), cpu, c.blue)
    graph(LEFT, y + METER, INNER, CPU_GRAPH - 10, history.cpu, 100, c.blue)
    y = y + METER + CPU_GRAPH
    meter(y, 'Memory', parse('${mem} of ${memmax}'), number('${memperc}'), c.orange)
    y = y + METER
    for _, path in ipairs(mounts) do
        meter(y, path == '/' and 'Disk' or path,
            parse('${fs_used ' .. path .. '} of ${fs_size ' .. path .. '}'),
            number('${fs_used_perc ' .. path .. '}'), c.purple)
        y = y + METER
    end
    if battery then
        local level = tonumber(read(battery)) or 0
        meter(y, 'Battery', ('%d%%'):format(level), level, level > 20 and c.green or c.red)
        y = y + METER
    end

    separator(y + 4)
    network(y + 14, net)
    y = y + 14 + NETWORK
    if jotack.processes > 0 then
        separator(y + 14)
        processes(y + SPACE)
        y = y + SPACE + PROCESSES
    end
    separator(y + 12)
    system(y + SPACE - 4)
end

local function window_height()
    local h = TITLEBAR + 10 + METER + CPU_GRAPH + METER * (1 + #mounts + (battery and 1 or 0))
    h = h + 14 + NETWORK + SPACE - 4 + SYSTEM + 12
    if jotack.processes > 0 then h = h + SPACE + PROCESSES end
    return h + 2 * MARGIN
end

---------------------------------------------------------------------
-- ENTRY POINTS
---------------------------------------------------------------------
function jotack_size()
    return WIDTH, jotack.layout == 'window' and window_height() or widgets_height()
end

-- conky makes the Cairo module available after reading conky.conf, so it has
-- to be loaded the first time something is drawn
local cairo_ready
local function load_cairo()
    if cairo_ready == nil then
        cairo_ready = pcall(require, 'cairo')
        pcall(require, 'cairo_xlib')  -- separate module in newer versions
        if not cairo_ready then
            print('jotack-mac: this conky has no Lua Cairo support (in Debian and Ubuntu, install conky-all)')
        end
    end
    return cairo_ready
end

local last_update = -1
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
    extents = extents or cairo_text_extents_t:create()
    _, jotack_height = jotack_size()

    local net = interface()
    local updates = number('${updates}')
    if updates ~= last_update then
        last_update = updates
        record('cpu', number('${cpu}'))
        record('up', net and number('${upspeedf ' .. net .. '}') or 0)
        record('down', net and number('${downspeedf ' .. net .. '}') or 0)
    end

    if jotack.layout == 'window' then draw_window(net) else draw_widgets(net) end

    cairo_destroy(cr)
    if own then cairo_surface_destroy(surface) end
end
