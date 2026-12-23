-- Vaporwave: striped sunset over a neon grid
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')
jotack.folder = folder
dofile(folder .. '../jotack-common/jotack.lua')

local J = jotack
local X, W, PAD = 8, 304, 20
local LEFT, RIGHT, INNER = X + PAD, X + W - PAD, W - 2 * PAD
local PINK, CYAN, PURPLE, YELLOW, TEXT = 0xff71ce, 0x01cdfe, 0xb967ff, 0xfffb96, 0xf6e9ff
local COLORS = { cpu = PINK, memory = CYAN, disk = PURPLE, battery = 0x05ffa1 }
local SCENE, HORIZON, METER, NETWORK, ROW, TITLE = 200, 142, 34, 96, 20, 28

local processes = J.processes > 0 and TITLE + J.processes * ROW + 8 or 0
local height = SCENE + 8 + J.meter_count * METER + 10 + NETWORK + processes + TITLE + J.system_count * ROW + 12

-- Title with the letters spread out
local function title(y, str)
    local x = LEFT
    for char in str:gmatch('.') do
        J.text(x + 1.2, y + 1.2, char, 12, CYAN, { bold = true, alpha = 0.8 })
        x = x + J.text(x, y, char, 12, PINK, { bold = true }) + 5
    end
    cairo_rectangle(J.cr, x + 4, y - 5, RIGHT - x - 4, 1)
    J.color(PINK, 0.5)
    cairo_fill(J.cr)
end

local function scene(cr, y)
    local horizon, middle = y + HORIZON, X + W / 2
    cairo_rectangle(cr, X, y, W, HORIZON)
    J.gradient(y, horizon, { { 0, 0x1a0b3b }, { 0.45, 0x6b2a8c }, { 0.8, 0xe0559a }, { 1, 0xffa07a } })
    cairo_fill(cr)
    for _, s in ipairs({ { 24, 18 }, { 60, 44 }, { 95, 14 }, { 230, 26 }, { 268, 52 }, { 286, 16 }, { 40, 74 }, { 205, 10 } }) do
        J.box(X + s[1], y + s[2], 1.5, 1.5, 0xffffff, 0.8)
    end

    -- Sun, cut in stripes that get thicker near the horizon
    local radius, center = 62, horizon - 44
    cairo_save(cr)
    cairo_rectangle(cr, X, y, W, HORIZON)
    cairo_clip(cr)
    local bands = { { center - radius, center + 2 }, { center + 5, center + 14 }, { center + 18, center + 25 },
        { center + 30, center + 35 }, { center + 41, center + 44 } }
    for _, b in ipairs(bands) do cairo_rectangle(cr, X, b[1], W, b[2] - b[1]) end
    cairo_clip(cr)
    cairo_new_sub_path(cr)
    cairo_arc(cr, middle, center, radius, 0, 2 * math.pi)
    J.gradient(center - radius, horizon, { { 0, YELLOW }, { 0.5, 0xff9a5c }, { 1, 0xff3fa4 } })
    cairo_fill(cr)
    cairo_restore(cr)

    -- Floor with perspective
    cairo_rectangle(cr, X, horizon, W, SCENE - HORIZON)
    J.gradient(horizon, y + SCENE, { { 0, 0x3b1064 }, { 1, 0x14062e } })
    cairo_fill(cr)
    cairo_save(cr)
    cairo_rectangle(cr, X, horizon, W, SCENE - HORIZON)
    cairo_clip(cr)
    for i = -14, 14 do
        J.line(middle + i * 12, horizon, middle + i * 62, y + SCENE, CYAN, 0.55, 1)
    end
    for i = 0, 6 do
        local gy = horizon + (SCENE - HORIZON) * (i / 6) ^ 1.8
        J.line(X, gy, X + W, gy, CYAN, 0.35 + i * 0.09, 1)
    end
    cairo_restore(cr)
    J.line(X, horizon, X + W, horizon, 0xffffff, 0.7, 1.2)

    -- Clock, with a colored offset like a bad video tape
    J.text(middle - 2.5, y + 112, J.time, 62, CYAN, { align = 'center', bold = true, alpha = 0.85 })
    J.text(middle + 2.5, y + 112, J.time, 62, 0xff2a9d, { align = 'center', bold = true, alpha = 0.85 })
    J.text(middle, y + 112, J.time, 62, 0xffffff, { align = 'center', bold = true })
    J.text(middle, y + SCENE - 22, (J.weekday .. '  ' .. J.date):upper(), 12, 0xffffff,
        { align = 'center', bold = true, glow = 0x14062e })
end

local function draw(cr)
    local y = 8
    J.shadow(X, y, W, height, 6, 5, 0.07)
    cairo_save(cr)
    J.rounded(X, y, W, height, 6)
    cairo_clip(cr)
    cairo_rectangle(cr, X, y, W, height)
    J.gradient(y + SCENE, y + height, { { 0, 0x14062e, 0.95 }, { 1, 0x2d1259, 0.95 } })
    cairo_fill(cr)
    scene(cr, y)
    cairo_restore(cr)
    J.rounded(X + 0.5, y + 0.5, W - 1, height - 1, 6)
    J.color(PINK, 0.8)
    cairo_set_line_width(cr, 1)
    cairo_stroke(cr)
    y = y + SCENE + 8

    for i, m in ipairs(J.meters) do
        local top, hex = y + (i - 1) * METER, COLORS[m[1]]
        J.text(LEFT, top + 16, m[2], 12, TEXT, { bold = true })
        J.text(RIGHT, top + 16, (m[4] ~= '' and m[4] .. '   ' or '') .. m[3] .. '%', 11, hex, { align = 'right' })
        J.box(LEFT, top + 22, INNER, 5, hex, 0.2)
        local w = INNER * math.min(m[3], 100) / 100
        J.box(LEFT - 1, top + 20, w + 2, 9, hex, 0.25)
        J.box(LEFT, top + 22, w, 5, hex)
    end
    y = y + J.meter_count * METER + 10

    title(y + 16, 'NETWORK')
    if J.net then
        J.text(LEFT, y + 34, J.net.name, 11, TEXT, { alpha = 0.75 })
        J.text(RIGHT, y + 34, J.net.address, 11, TEXT, { align = 'right', alpha = 0.75 })
        local half = (INNER - PAD) / 2
        for i, item in ipairs({ { '↓ ' .. J.net.down, 'down', CYAN }, { '↑ ' .. J.net.up, 'up', PINK } }) do
            local x = LEFT + (i - 1) * (half + PAD)
            J.text(x, y + 52, item[1], 12, item[3], { bold = true })
            J.graph(x, y + 58, half, 28, J.history[item[2]], J.peak(J.history[item[2]]), item[3], 0.25)
        end
    else
        J.text(LEFT, y + 38, 'Not connected', 12, TEXT)
    end
    y = y + NETWORK

    if J.processes > 0 then
        title(y + 16, 'PROCESSES')
        for i, p in ipairs(J.top) do
            J.text(LEFT, y + 16 + i * ROW, p[1], 12, TEXT, { max = INNER - 70 })
            J.text(RIGHT, y + 16 + i * ROW, p[2], 12, CYAN, { align = 'right' })
        end
        y = y + processes
    end

    title(y + 16, 'SYSTEM')
    for i, s in ipairs(J.system) do
        J.text(LEFT, y + 16 + i * ROW, s[1], 12, TEXT, { alpha = 0.75 })
        J.text(RIGHT, y + 16 + i * ROW, s[2], 12, TEXT, { align = 'right', max = INNER - 60 })
    end
end

jotack.style = { font = 'DejaVu Sans', width = W + 16, height = height + 18, draw = draw }
