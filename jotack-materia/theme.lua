-- Materia: flat Material Design, with an app bar and cards
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')
jotack.folder = folder
dofile(folder .. '../jotack-common/jotack.lua')

local J = jotack
local dark = J.theme ~= 'light'
local c = dark and {
    window = 0x212121, card = 0x2f2f2f, bar = 0x303f9f, on_bar = 0xffffff,
    text = 0xffffff, muted = 0xb0b0b0, line = 0xffffff,
    cpu = 0x8c9eff, memory = 0xff80ab, disk = 0x80cbc4, battery = 0xa5d6a7,
} or {
    window = 0xf5f5f5, card = 0xffffff, bar = 0x3f51b5, on_bar = 0xffffff,
    text = 0x212121, muted = 0x6b6b6b, line = 0x000000,
    cpu = 0x3f51b5, memory = 0xe91e63, disk = 0x00897b, battery = 0x43a047,
}

local X, W, PAD = 8, 304, 16
local BAR, GAP, GRAPH, METER, ROW = 88, 8, 118, 34, 22
local LEFT, RIGHT, INNER = X + GAP + PAD, X + W - GAP - PAD, W - 2 * (GAP + PAD)
local meters = 14 + (J.meter_count - 1) * METER
local network = 88
local processes = J.processes > 0 and 34 + J.processes * ROW or 0
local system = 12 + J.system_count * ROW
local height = BAR + GRAPH + meters + network + processes + system + GAP * (J.processes > 0 and 6 or 5)

local function card(y, h)
    J.shadow(X + GAP, y, W - 2 * GAP, h, 4, 2, dark and 0.16 or 0.07)
    J.rounded(X + GAP, y, W - 2 * GAP, h, 4)
    J.color(c.card)
    cairo_fill(J.cr)
end

local function progress(y, percent, hex)
    J.box(LEFT, y, INNER, 4, hex, 0.25)
    J.box(LEFT, y, INNER * math.min(percent, 100) / 100, 4, hex)
end

local function draw(cr)
    local y = 8
    J.shadow(X, y, W, height, 4, 5, 0.07)
    J.rounded(X, y, W, height, 4)
    J.color(c.window)
    cairo_fill_preserve(cr)
    cairo_save(cr)
    cairo_clip(cr)
    J.box(X, y, W, BAR, c.bar)
    for i = 1, 4 do J.box(X, y + BAR + i - 1, W, 1, 0x000000, 0.20 - i * 0.04) end
    cairo_restore(cr)
    J.text(LEFT - 8, y + 56, J.time, 44, c.on_bar)
    J.text(RIGHT + 8, y + 38, J.weekday, 16, c.on_bar, { align = 'right', bold = true })
    J.text(RIGHT + 8, y + 56, J.date, 12, c.on_bar, { align = 'right', alpha = 0.8 })
    J.text(LEFT - 8, y + 76, J.host, 12, c.on_bar, { alpha = 0.8, max = INNER })
    y = y + BAR + GAP

    card(y, GRAPH)
    local cpu = J.meters[1]
    J.text(LEFT, y + 26, 'Processor', 14, c.text, { bold = true })
    J.text(LEFT, y + 43, cpu[4], 12, c.muted)
    J.text(RIGHT, y + 40, cpu[3] .. '%', 28, c.cpu, { align = 'right' })
    J.graph(LEFT, y + 56, INNER, 48, J.history.cpu, 100, c.cpu, 0.25, 2)
    y = y + GRAPH + GAP

    card(y, meters)
    for i = 2, #J.meters do
        local m, top = J.meters[i], y + 8 + (i - 2) * METER
        J.text(LEFT, top + 16, m[2], 13, c.text)
        J.text(RIGHT, top + 16, (m[4] ~= '' and m[4] .. '   ' or '') .. m[3] .. '%', 12, c.muted, { align = 'right' })
        progress(top + 23, m[3], c[m[1]])
    end
    y = y + meters + GAP

    card(y, network)
    J.text(LEFT, y + 26, 'Network', 14, c.text, { bold = true })
    if J.net then
        J.text(RIGHT, y + 26, J.net.name .. '  ' .. J.net.address, 12, c.muted, { align = 'right' })
        local half = (INNER - PAD) / 2
        for i, item in ipairs({ { 'Down  ' .. J.net.down, 'down', c.disk }, { 'Up  ' .. J.net.up, 'up', c.memory } }) do
            local x = LEFT + (i - 1) * (half + PAD)
            J.text(x, y + 45, item[1], 13, c.text)
            J.graph(x, y + 52, half, 26, J.history[item[2]], J.peak(J.history[item[2]]), item[3], 0.25)
        end
    else
        J.text(LEFT, y + 48, 'Not connected', 13, c.muted)
    end
    y = y + network + GAP

    if J.processes > 0 then
        card(y, processes)
        J.text(LEFT, y + 24, 'Top processes', 14, c.text, { bold = true })
        for i, p in ipairs(J.top) do
            J.text(LEFT, y + 24 + i * ROW, p[1], 13, c.text, { max = INNER - 70 })
            J.text(RIGHT, y + 24 + i * ROW, p[2], 12, c.muted, { align = 'right' })
        end
        y = y + processes + GAP
    end

    card(y, system)
    for i, s in ipairs(J.system) do
        J.text(LEFT, y + i * ROW, s[1], 13, c.muted)
        J.text(RIGHT, y + i * ROW, s[2], 13, c.text, { align = 'right', max = INNER - 70 })
    end
end

jotack.style = { font = 'Roboto', width = W + 16, height = height + 18, draw = draw }
