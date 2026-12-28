WIDTH, HEIGHT = 960, 540

function love.conf(t)
	t.version = "11.5"
	for _, module in ipairs({ 'window', 'graphics', 'audio', 'sound', 'physics', 'joystick' }) do t.modules[module] = false end
end
