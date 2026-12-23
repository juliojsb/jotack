-- Window settings shared by several Jotack styles. It is loaded from the conky.conf
-- file of each style.
local style = jotack.style
local interval = style.interval or 1  -- in seconds, shorter in animated styles

conky.config = {
    lua_load = jotack.folder .. 'theme.lua',
    lua_draw_hook_post = 'jotack',

    -- Window
    alignment = jotack.position,
    gap_x = 20,
    gap_y = 40,
    minimum_width = math.ceil(style.width),
    maximum_width = math.ceil(style.width),
    minimum_height = math.ceil(style.height),
    border_inner_margin = 0,
    border_outer_margin = 0,
    border_width = 0,
    draw_borders = false,
    own_window = true,
    own_window_class = 'Conky',
    own_window_title = 'jotack',
    own_window_type = 'desktop',  -- try 'normal' if it disappears
    own_window_hints = 'undecorated,below,sticky,skip_taskbar,skip_pager',

    -- Transparent window. conky 1.23 merged color and opacity in
    -- own_window_color, the other three are for older versions, so a few
    -- warnings when starting are normal
    own_window_color = '#00000000',
    own_window_colour = '000000',
    own_window_argb_visual = true,
    own_window_argb_value = 0,

    double_buffer = true,
    use_xft = true,
    override_utf8_locale = true,

    -- Data
    update_interval = interval,
    cpu_avg_samples = math.min(10, math.ceil(2 / interval)),
    net_avg_samples = math.min(10, math.ceil(2 / interval)),
    no_buffers = true,
    short_units = true,
    top_name_width = 24,
}

-- Everything is drawn by Lua. The space is needed, because recent
-- versions of conky draw nothing if the text is empty
conky.text = ' '
