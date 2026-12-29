-- NOTE: if the resolution below is not supported by the screen
-- and fullscreen = true, love will fail to load. however if fullscreen = false
-- everything works fine and you can even toggleFullscreen
WIDTH = 1920/2
HEIGHT = 1080/2

function love.conf(t)
	t.identity = nil
	t.version = "11.5"
	t.console = false
	t.window.title = "Super Turtle Riding Cat"
	t.window.width = WIDTH
	t.window.height = HEIGHT
	t.window.fullscreen = false
	t.window.vsync = 1
	t.window.msaa = 0
	t.modules.physics = false
end
