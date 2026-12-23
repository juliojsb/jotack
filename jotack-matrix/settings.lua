-- Settings of this style. Restart conky after changing them
jotack = {
    interval  = 0.2,               -- seconds between frames. 1 uses less CPU
    -- Characters of the rain. With a Japanese monospaced font you can use katakana,
    -- for example: 'ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉ0123456789'
    characters = '0123456789ABCDEFXZΔΛΞΠΣΦΨΩЖЦЧШЩЭЮЯ<>*+=|:',
    position  = 'top_right',       -- top_left, bottom_right, middle_right...
    mounts    = { '/', '/home' },  -- only shown if they are mounted
    processes = 3,                 -- top processes to list, 0 to hide them
    font      = nil,               -- for example 'Ubuntu'. nil: the font of the style
}
