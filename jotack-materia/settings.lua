-- Settings of this style. Restart conky after changing them
jotack = {
    theme     = os.getenv('JOTACK_THEME') or 'dark',  -- 'dark' or 'light'
    position  = 'top_right',       -- top_left, bottom_right, middle_right...
    mounts    = { '/', '/home' },  -- only shown if they are mounted
    processes = 3,                 -- top processes to list, 0 to hide them
    font      = nil,               -- for example 'Ubuntu'. nil: the font of the style
}
