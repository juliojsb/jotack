-- Vista: glass panel with reflections, dials and glossy bars
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')
jotack.folder = folder
dofile(folder .. '../jotack-common/jotack.lua')

local J = jotack
local X, W, PAD = 10, 300, 20
local LEFT, RIGHT, INNER = X + PAD, X + W - PAD, W - 2 * PAD
local TITLE, CLOCK, DIALS, METER, NETWORK, ROW = 32, 64, 136, 36, 122, 19
local TEXT, MUTED = 0xffffff, 0xc4d6e4

local processes = J.processes > 0 and 14 + J.processes * ROW or 0
local content = CLOCK + DIALS + (J.meter_count - 2) * METER + NETWORK + processes + 14 + J.system_count * ROW + 8
local height = TITLE + content + 10

local function label(x, y, str, size, o)
    o = o or {}
    J.text(x + 0.7, y + 1, str, size, 0x000000, { align = o.align, bold = o.bold, max = o.max, alpha = 0.6 })
    J.text(x, y, str, size, o.color or TEXT, o)
end

local function separator(y)
    J.line(LEFT, y + 0.5, RIGHT, y + 0.5, 0x000000, 0.45)
    J.line(LEFT, y + 1.5, RIGHT, y + 1.5, 0xffffff, 0.18)
end

local function dial(cr, x, y, r, percent, name)
    local from, to = math.pi * 0.75, math.pi * 2.25
    -- Metal ring and face
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y, r, 0, 2 * math.pi)
    J.gradient(y - r, y + r, { { 0, 0xf4f8fb }, { 0.5, 0x7d8c98 }, { 1, 0xd5dde3 } })
    cairo_fill(cr)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y, r - 4, 0, 2 * math.pi)
    J.gradient(y - r, y + r, { { 0, 0x05080b }, { 1, 0x33414d } })
    cairo_fill(cr)
    -- Scale: green, yellow and red
    cairo_set_line_width(cr, 3)
    for _, zone in ipairs({ { 0, 0.6, 0x5fd35f }, { 0.6, 0.85, 0xf2d23c }, { 0.85, 1, 0xf0503c } }) do
        cairo_new_sub_path(cr)
        cairo_arc(cr, x, y, r - 9, from + (to - from) * zone[1], from + (to - from) * zone[2])
        J.color(zone[3], 0.9)
        cairo_stroke(cr)
    end
    for i = 0, 10 do
        local a = from + (to - from) * i / 10
        J.line(x + math.cos(a) * (r - 12), y + math.sin(a) * (r - 12),
            x + math.cos(a) * (r - 17), y + math.sin(a) * (r - 17), 0xffffff, 0.8, 1)
    end
    J.text(x, y + r - 11, percent .. '%', 12, TEXT, { align = 'center', bold = true })
    J.text(x, y - 12, name, 10, MUTED, { align = 'center' })
    local a = from + (to - from) * math.min(percent, 100) / 100
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)
    J.line(x - math.cos(a) * 7, y - math.sin(a) * 7,
        x + math.cos(a) * (r - 14), y + math.sin(a) * (r - 14), 0xff5a36, 1, 2.2)
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_BUTT)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y, 4.5, 0, 2 * math.pi)
    J.gradient(y - 5, y + 5, { { 0, 0xffffff }, { 1, 0x76838e } })
    cairo_fill(cr)
    -- Reflection in the upper half
    cairo_save(cr)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y, r - 4, 0, 2 * math.pi)
    cairo_clip(cr)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x, y - r * 0.95, r * 1.05, 0, 2 * math.pi)
    J.gradient(y - r, y, { { 0, 0xffffff, 0.40 }, { 1, 0xffffff, 0.06 } })
    cairo_fill(cr)
    cairo_restore(cr)
end

local function glossy_bar(cr, x, y, w, percent, low, high)
    J.rounded(x, y, w, 12, 3)
    J.gradient(y, y + 12, { { 0, 0x000000, 0.55 }, { 1, 0x4a5a66, 0.55 } })
    cairo_fill(cr)
    if percent > 0 then
        J.rounded(x + 1, y + 1, math.max(5, (w - 2) * math.min(percent, 100) / 100), 10, 2)
        J.gradient(y + 1, y + 11, { { 0, high }, { 0.48, low }, { 0.52, low }, { 1, high } })
        cairo_fill_preserve(cr)
        J.gradient(y + 1, y + 11, { { 0, 0xffffff, 0.65 }, { 0.48, 0xffffff, 0.22 }, { 0.5, 0xffffff, 0 }, { 1, 0xffffff, 0.1 } })
        cairo_fill(cr)
    end
    J.rounded(x + 0.5, y + 0.5, w - 1, 11, 3)
    J.color(0xffffff, 0.45)
    cairo_set_line_width(cr, 1)
    cairo_stroke(cr)
end

local function glass(cr, y)
    J.shadow(X, y, W, height, 8, 7, 0.06)
    J.rounded(X, y, W, height, 8)
    J.gradient(y, y + height, { { 0, 0x8fb8d6, 0.62 }, { 0.12, 0x2b4a63, 0.66 }, { 0.7, 0x0d1c29, 0.74 }, { 1, 0x3f6d8c, 0.68 } })
    cairo_fill_preserve(cr)
    cairo_save(cr)
    cairo_clip(cr)
    -- Diagonal streaks of light
    for _, s in ipairs({ { 20, 70, 0.10 }, { 110, 30, 0.07 }, { 165, 90, 0.05 } }) do
        cairo_move_to(cr, X + s[1] + 90, y)
        cairo_line_to(cr, X + s[1] + 90 + s[2], y)
        cairo_line_to(cr, X + s[1] + s[2] - 130, y + height)
        cairo_line_to(cr, X + s[1] - 130, y + height)
        cairo_close_path(cr)
        J.color(0xffffff, s[3])
        cairo_fill(cr)
    end
    cairo_rectangle(cr, X, y, W, TITLE / 2)
    J.gradient(y, y + TITLE / 2, { { 0, 0xffffff, 0.55 }, { 1, 0xffffff, 0.16 } })
    cairo_fill(cr)
    cairo_restore(cr)
    cairo_set_line_width(cr, 1)
    J.rounded(X + 0.5, y + 0.5, W - 1, height - 1, 8)
    J.color(0x0a141c, 0.85)
    cairo_stroke(cr)
    J.rounded(X + 1.5, y + 1.5, W - 3, height - 3, 7)
    J.color(0xffffff, 0.55)
    cairo_stroke(cr)
end

local function draw(cr)
    local y = 9
    glass(cr, y)
    J.text(LEFT - 8, y + 21, J.host, 12, 0x101418, { glow = 0xffffff, max = 180 })
    y = y + TITLE

    label(LEFT, y + 42, J.time, 40)
    label(RIGHT, y + 24, J.weekday, 14, { align = 'right', bold = true })
    label(RIGHT, y + 42, J.date, 12, { align = 'right', color = MUTED })
    y = y + CLOCK

    local cpu, memory = J.meters[1], J.meters[2]
    dial(cr, LEFT + INNER * 0.25, y + 56, 54, cpu[3], 'CPU')
    dial(cr, LEFT + INNER * 0.75, y + 56, 54, memory[3], 'MEMORY')
    label(LEFT + INNER * 0.25, y + 126, cpu[4], 11, { align = 'center', color = MUTED })
    label(LEFT + INNER * 0.75, y + 126, memory[4], 11, { align = 'center', color = MUTED })
    y = y + DIALS

    for i = 3, #J.meters do
        local m = J.meters[i]
        label(LEFT, y + 13, m[2], 12)
        label(RIGHT, y + 13, m[4] ~= '' and m[4] or m[3] .. '%', 11, { align = 'right', color = MUTED })
        if m[1] == 'battery' and m[3] <= 20 or m[1] == 'disk' and m[3] >= 90 then
            glossy_bar(cr, LEFT, y + 18, INNER, m[3], 0xb01212, 0xf06060)
        else
            glossy_bar(cr, LEFT, y + 18, INNER, m[3], 0x129a12, 0x6fe06f)
        end
        y = y + METER
    end

    label(LEFT, y + 16, 'Network', 12)
    J.box(LEFT, y + 24, INNER, 56, 0x000000, 0.75)
    for i = 0, 13 do J.line(LEFT + i * 20 + 0.5, y + 24, LEFT + i * 20 + 0.5, y + 80, 0x1c7a3c, 0.55) end
    for i = 0, 4 do J.line(LEFT, y + 24.5 + i * 14, RIGHT, y + 24.5 + i * 14, 0x1c7a3c, 0.55) end
    if J.net then
        label(RIGHT, y + 16, J.net.name .. '  ' .. J.net.address, 11, { align = 'right', color = MUTED })
        local peak = math.max(J.peak(J.history.down), J.peak(J.history.up))
        J.graph(LEFT, y + 28, INNER, 50, J.history.down, peak, 0x5cf07a, 0.2)
        J.graph(LEFT, y + 28, INNER, 50, J.history.up, peak, 0xf2d23c, 0)
        label(LEFT, y + 97, '↓ ' .. J.net.down, 12, { color = 0x8df5a2 })
        label(RIGHT, y + 97, '↑ ' .. J.net.up, 12, { align = 'right', color = 0xf6df72 })
    else
        label(LEFT, y + 97, 'Not connected', 12)
    end
    separator(y + 109)
    y = y + NETWORK

    if J.processes > 0 then
        for i, p in ipairs(J.top) do
            label(LEFT, y + i * ROW - 4, p[1], 12, { max = INNER - 70 })
            label(RIGHT, y + i * ROW - 4, p[2], 12, { align = 'right', color = MUTED })
        end
        separator(y + J.processes * ROW + 5)
        y = y + processes + 4
    end
    for i, s in ipairs(J.system) do
        label(LEFT, y + i * ROW - 2, s[1], 12, { color = MUTED })
        label(RIGHT, y + i * ROW - 2, s[2], 12, { align = 'right', max = INNER - 60 })
    end
end

jotack.style = { font = 'Segoe UI', width = W + 20, height = height + 22, draw = draw }
