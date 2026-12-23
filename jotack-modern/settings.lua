-- Settings of this style. Restart conky after changing them
jotack = {
    theme     = os.getenv('JOTACK_THEME') or 'dark',  -- 'dark' or 'light'
    position  = 'middle_right',    -- top_left, bottom_right, middle_middle...
    opacity   = 235,               -- 0 (transparent) to 255 (solid)
    width     = 272,               -- in pixels
    font      = 'Inter,Noto Sans,DejaVu Sans',  -- the first one installed is used
    mounts    = { '/', '/home' },  -- only shown if they are mounted
    processes = 3,                 -- top processes to list, 0 to hide them
}
