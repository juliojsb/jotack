-- Settings of this style. Restart conky after changing them
jotack = {
    layout    = os.getenv('JOTACK_LAYOUT') or 'widgets',  -- 'widgets' or 'window'
    theme     = os.getenv('JOTACK_THEME') or 'dark',      -- 'dark' or 'light'
    position  = 'top_right',       -- top_left, bottom_right, middle_right...
    font      = 'Inter',           -- the default font is used if missing
    opacity   = 0.88,              -- from 0 (transparent) to 1 (solid)
    mounts    = { '/', '/home' },  -- 'widgets' only shows the first one
    processes = 3,                 -- top processes to list, 0 to hide them
}
