-- Matrix: green phosphor terminal with falling characters
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')
jotack.folder = folder
dofile(folder .. '../jotack-common/jotack.lua')

local J = jotack

local X, W, CELL_W, CELL_H, PAD, ROW = 6, 312, 12, 15, 14, 18
local GREEN, BRIGHT, WHITE, RED = 0x00d848, 0x7dff9e, 0xe0ffe8, 0xff4d4d
local LEFT, RIGHT, INNER = X + 2 * PAD, X + W - 2 * PAD, W - 4 * PAD
local BARS = 28

local HEAD, NETWORK, GAP = 84, 84, 26
local meters = J.meter_count * 34 + 12
local processes = J.processes > 0 and J.processes * ROW + 32 or 0
local system = J.system_count * ROW + 14
local height = HEAD + meters + NETWORK + processes + system + GAP * (J.processes > 0 and 4 or 3) + 2 * PAD

local glyphs = {}
for char in J.characters:gmatch('[^\128-\191][\128-\191]*') do glyphs[#glyphs + 1] = char end
local columns, lines = math.floor(W / CELL_W), math.floor(height / CELL_H)
local rain = {}
math.randomseed(os.time())
for i = 1, 2 * columns do  -- two drops per column
    rain[i] = { column = (i - 1) % columns, head = math.random(-lines, lines), speed = 0.3 + math.random() * 0.8,
        length = math.random(10, 30), chars = {} }
    for j = 1, lines do rain[i].chars[j] = glyphs[math.random(#glyphs)] end
end

local function draw_rain(cr)
    cairo_select_font_face(cr, J.font or J.style.font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
    cairo_set_font_size(cr, 13)
    for i, drop in ipairs(rain) do
        drop.head = drop.head + drop.speed
        if drop.head - drop.length > lines then
            drop.head, drop.speed, drop.length = math.random(-15, 0), 0.3 + math.random() * 0.8, math.random(10, 30)
        end
        drop.chars[math.random(lines)] = glyphs[math.random(#glyphs)]
        local head = math.floor(drop.head)
        for j = math.max(1, head - drop.length), math.min(lines, head) do
            local fade = 1 - (head - j) / drop.length
            if j == head then J.color(WHITE) else J.color(GREEN, fade) end
            cairo_move_to(cr, X + drop.column * CELL_W + 2, 6 + j * CELL_H - 3)
            cairo_show_text(cr, drop.chars[j])
        end
    end
end

local function panel(cr, y, h, title)
    J.box(X + PAD, y, W - 2 * PAD, h, 0x000a03, 0.66)
    J.color(GREEN, 0.55)
    cairo_set_line_width(cr, 1)
    cairo_rectangle(cr, X + PAD + 0.5, y + 0.5, W - 2 * PAD - 1, h - 1)
    cairo_stroke(cr)
    if title then
        J.box(LEFT - 4, y - 7, #title * 7.3 + 8, 14, 0x000a03)
        J.text(LEFT, y + 4, title, 12, BRIGHT, { bold = true })
    end
end

local function draw(cr)
    J.rounded(X, 6, W, height, 4)
    J.color(0x000500, 0.94)
    cairo_fill_preserve(cr)
    cairo_save(cr)
    cairo_clip(cr)
    draw_rain(cr)
    cairo_restore(cr)

    local y = 6 + PAD
    panel(cr, y, HEAD)
    J.text(X + W / 2, y + 48, J.time, 46, BRIGHT, { align = 'center', bold = true, glow = GREEN })
    J.text(X + W / 2, y + 71, J.weekday .. ', ' .. J.date, 12, GREEN, { align = 'center' })
    y = y + HEAD + GAP

    panel(cr, y, meters, 'resources')
    for i, m in ipairs(J.meters) do
        local top = y + 8 + (i - 1) * 34
        local bad = m[1] == 'battery' and m[3] <= 20 or m[1] ~= 'battery' and m[3] >= 90
        J.text(LEFT, top + 14, m[2]:lower(), 12, GREEN)
        J.text(RIGHT, top + 14, (m[4] ~= '' and m[4] .. '  ' or '') .. m[3] .. '%', 12, BRIGHT, { align = 'right' })
        local step = INNER / BARS
        for b = 0, BARS - 1 do
            local on = (b + 0.5) * 100 / BARS <= m[3]
            J.box(LEFT + b * step, top + 20, step - 2, 7, bad and RED or GREEN, on and 1 or 0.18)
        end
    end
    y = y + meters + GAP

    panel(cr, y, NETWORK, 'network')
    if J.net then
        J.text(LEFT, y + 24, J.net.name, 12, GREEN)
        J.text(RIGHT, y + 24, J.net.address, 12, BRIGHT, { align = 'right' })
        local half = (INNER - PAD) / 2
        for i, item in ipairs({ { 'rx ' .. J.net.down, 'down' }, { 'tx ' .. J.net.up, 'up' } }) do
            local x = LEFT + (i - 1) * (half + PAD)
            J.text(x, y + 42, item[1], 12, BRIGHT)
            J.graph(x, y + 49, half, 26, J.history[item[2]], J.peak(J.history[item[2]]), GREEN, 0.25, 1.2)
        end
    else
        J.text(LEFT, y + 30, 'no carrier', 12, RED)
    end
    y = y + NETWORK + GAP

    if J.processes > 0 then
        panel(cr, y, processes - 12, 'processes')
        for i, p in ipairs(J.top) do
            J.text(LEFT, y + 8 + i * ROW, p[1], 12, GREEN, { max = INNER - 70 })
            J.text(RIGHT, y + 8 + i * ROW, p[2], 12, BRIGHT, { align = 'right' })
        end
        y = y + processes - 12 + GAP
    end

    panel(cr, y, system + 6, 'system')
    for i, s in ipairs(J.system) do
        J.text(LEFT, y + 6 + i * ROW, s[1]:lower(), 12, GREEN)
        J.text(RIGHT, y + 6 + i * ROW, s[2], 12, BRIGHT, { align = 'right', max = INNER - 60 })
    end
end

jotack.style = { font = 'DejaVu Sans Mono', width = W + 12, height = height + 12, interval = J.interval, draw = draw }
