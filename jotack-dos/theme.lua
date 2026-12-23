-- DOS: text mode program of the 80s, drawn over a grid of characters
local folder = debug.getinfo(1, 'S').source:match('^@(.*/)') or './'
dofile(folder .. 'settings.lua')
jotack.folder = folder
dofile(folder .. '../jotack-common/jotack.lua')

local J = jotack
local COLS, CW, CH, MARGIN = 38, 9, 17, 6
local BLUE, CYAN, WHITE, YELLOW, GRAY = 0x0000a8, 0x00a8a8, 0xfcfcfc, 0xfcfc54, 0xa8a8a8
local GREEN, RED, BLACK, AQUA = 0x54fc54, 0xfc5454, 0x000000, 0x54fcfc

local rows = 1 + 4 + (2 + J.meter_count) + 5 + (J.processes > 0 and 2 + J.processes or 0)
    + 2 + J.system_count + 2

local function cell(col, row) return MARGIN + col * CW, MARGIN + row * CH end

-- Every character goes in its own cell, so any monospaced font fits
local function put(col, row, str, fg, bg)
    local cr = J.cr
    cairo_select_font_face(cr, J.font or J.style.font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_BOLD)
    cairo_set_font_size(cr, 14)
    for char in str:gmatch('[^\128-\191][\128-\191]*') do
        if col >= COLS then break end
        local x, y = cell(col, row)
        if bg then J.box(x, y, CW, CH, bg) end
        if char ~= ' ' then
            J.color(fg)
            cairo_move_to(cr, x + 0.3, y + 13)
            cairo_show_text(cr, char)
        end
        col = col + 1
    end
end

local function length(str) return select(2, str:gsub('[^\128-\191]', '')) end
local function cut(str, max)
    local out, n = {}, 0
    for char in str:gmatch('[^\128-\191][\128-\191]*') do
        n = n + 1
        if n > max then break end
        out[n] = char
    end
    return table.concat(out)
end
local function put_right(col, row, str, fg, bg) put(col - length(str) + 1, row, str, fg, bg) end

-- Double line frame, drawn as lines so that there are no gaps
local function frame(row, count, title)
    local x, y = cell(0, row)
    local w, h = COLS * CW, count * CH
    J.box(x, y, w, h, BLUE)
    for _, d in ipairs({ 3, 6 }) do
        J.color(WHITE)
        cairo_set_line_width(J.cr, 1)
        cairo_rectangle(J.cr, x + d + 0.5, y + CH / 2 - 5 + d, w - 2 * d - 1, h - CH + 10 - 2 * d)
        cairo_stroke(J.cr)
    end
    local label = ' ' .. title .. ' '
    put(math.floor((COLS - #label) / 2), row, label, BLUE, CYAN)
end

-- Bar with the shaded blocks of the text mode
local function bar(col, row, count, percent, fg)
    local full = math.floor(count * math.min(percent, 100) / 100 + 0.5)
    for i = 0, count - 1 do
        local x, y = cell(col + i, row)
        if i < full then
            J.box(x, y + 2, CW, CH - 4, fg)
        else
            J.color(CYAN)
            for px = 0, CW - 1, 3 do
                for py = 2, CH - 3, 3 do
                    cairo_rectangle(J.cr, x + px + (py % 2), y + py, 1, 1)
                end
            end
            cairo_fill(J.cr)
        end
    end
end

local function draw(cr)
    cairo_set_antialias(cr, CAIRO_ANTIALIAS_NONE)
    -- Shadow and background, like the dialogs of the time
    J.box(MARGIN + CW, MARGIN + CH / 2, COLS * CW, rows * CH, BLACK, 0.55)
    J.box(MARGIN, MARGIN, COLS * CW, rows * CH, BLUE)

    local x, y = cell(0, 0)
    J.box(x, y, COLS * CW, CH, GRAY)
    for i, name in ipairs({ 'File', 'Disk', 'View', 'Help' }) do
        put(1 + (i - 1) * 6, 0, name, BLACK, GRAY)
        put(1 + (i - 1) * 6, 0, name:sub(1, 1), 0xa80000, GRAY)
    end
    put_right(COLS - 2, 0, J.time, BLACK, GRAY)

    local row = 1
    frame(row, 4, 'JOTACK')
    put(2, row + 1, cut(J.weekday:upper() .. ' ' .. J.date:upper(), COLS - 4), YELLOW)
    put(2, row + 2, cut('C:\\>MON ' .. J.host:upper(), COLS - 6), GRAY)
    if os.time() % 2 == 0 then
        local cx, cy = cell(2 + length(cut('C:\\>MON ' .. J.host:upper(), COLS - 6)), row + 2)
        J.box(cx, cy + CH - 5, CW, 3, WHITE)
    end
    row = row + 4

    frame(row, 2 + J.meter_count, 'RESOURCES')
    for i, m in ipairs(J.meters) do
        put(2, row + i, cut(m[2]:upper(), 8), WHITE)
        local bad = m[1] == 'battery' and m[3] <= 20 or m[1] ~= 'battery' and m[3] >= 90
        bar(11, row + i, 20, m[3], bad and RED or YELLOW)
        put_right(COLS - 3, row + i, m[3] .. '%', AQUA)
    end
    row = row + 2 + J.meter_count

    frame(row, 5, 'NETWORK')
    if J.net then
        put(2, row + 1, cut(J.net.name:upper(), 12), WHITE)
        put_right(COLS - 3, row + 1, J.net.address, AQUA)
        put(2, row + 2, 'RECV', WHITE)
        put_right(20, row + 2, J.net.down, GREEN)
        put_right(COLS - 3, row + 2, J.net.total_down, AQUA)
        put(2, row + 3, 'SENT', WHITE)
        put_right(20, row + 3, J.net.up, GREEN)
        put_right(COLS - 3, row + 3, J.net.total_up, AQUA)
    else
        put(2, row + 1, 'NOT READY READING NETWORK', RED)
        put(2, row + 2, 'ABORT, RETRY, FAIL?', WHITE)
    end
    row = row + 5

    if J.processes > 0 then
        frame(row, 2 + J.processes, 'PROGRAMS')
        for i, p in ipairs(J.top) do
            put(2, row + i, cut(p[1]:upper(), 22), YELLOW)
            put_right(COLS - 3, row + i, p[2], AQUA)
        end
        row = row + 2 + J.processes
    end

    frame(row, 2 + J.system_count, 'SYSTEM')
    for i, s in ipairs(J.system) do
        put(2, row + i, s[1]:upper(), WHITE)
        put_right(COLS - 3, row + i, cut(s[2]:upper(), 24), AQUA)
    end
    row = row + 2 + J.system_count

    -- Function keys
    x, y = cell(0, row)
    J.box(x, y, COLS * CW, 2 * CH, BLACK)
    for i, name in ipairs({ 'Help', 'Menu', 'View', 'Edit', 'Quit' }) do
        local key = i == 5 and '10' or tostring(i)
        local col = (i - 1) * 7 + 1
        put(col, row + 0.5, key, WHITE)
        put(col + #key, row + 0.5, name, BLACK, CYAN)
    end
end

jotack.style = {
    font = 'DejaVu Sans Mono',
    width = COLS * CW + 2 * MARGIN + CW, height = rows * CH + 2 * MARGIN + CH / 2,
    draw = draw,
}
