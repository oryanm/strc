-- NOTE: if the resolution below is not supported by the screen
-- and fullscreen = true, love will fail to load. however if fullscreen = false
-- everything works fine and you can even toggleFullscreen
WIDTH = 1920/2
HEIGHT = 1080/2

function love.conf(t)
	t.identity = nil                    -- The name of the save directory (string)
	t.version = "11.5"                  -- The LÖVE version this game was made for (string)
	t.console = false                   -- Attach a console (boolean, Windows only)
	t.window.title = "Super Turtle Riding Cat"
	t.window.width = WIDTH              -- The window width (number)
	t.window.height = HEIGHT            -- The window height (number)
	t.window.fullscreen = false         -- Enable fullscreen (boolean)
	t.window.vsync = 1                  -- Vertical sync mode (number)
	t.window.msaa = 0                   -- The number of samples for antialiasing (number)
	t.modules.joystick = false          -- Disable the modules the game doesn't use
	t.modules.physics = false
end
