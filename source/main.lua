require('extendedMath')
HardonCollider = require('lib.hardoncollider')
vector = require('lib.hump.vector')
require('lib.middleclass')
require('canvas')
require('camera')
require('const')
require('game')
require('level')
require('scenery')
require('hud')
require('menu')
require('turtleBody')
require('debugInfo')
require('keyboard')
require('mouse')
require('gamepad')
require('speakers')
require('effects')
require('force')
require('Trailable')
require('entities.GameObject')
require('entities.LivingObject')
require('entities.Turtle')
require('entities.Cat')
require('entities.Enemy')
require('entities.Tank')
require('entities.Pig')
require('entities.ShieldCarrier')
require('entities.Clinger')
require('entities.RatKing')
require('entities.Explosion')
require('entities.Weapon')
require('entities.MeleeWeapon')
require('entities.Hammer')
require('entities.Gun')
require('entities.Projectile')
require('entities.Drop')
require('spawner')

function love.load()
	-- LOVE stopped seeding math.random itself after 0.8
	math.randomseed(os.time())

	cati = love.graphics.newImage(IMAGE_RESOURCES_PATH .. "cat5.png")
	pointer = love.graphics.newImage(IMAGE_RESOURCES_PATH .. "pointer.png")

	speakers:load()
	canvas:load()
	effects:load()
	hud:load()
	menu:load()
	game:showTitle()
end

local accumulator	= 0
function love.update(dt)
	menu:update(dt)
	-- pause the game by not updating
	if game.paused then return end

	local frameTime = math.min(dt, 0.166666667)
	accumulator = accumulator + frameTime

	while accumulator >= DELTA do
		speakers.sound.cleanup()

		game:update(DELTA)

		camera:positionCamera()
		camera:update(DELTA)

		accumulator = accumulator - DELTA
	end

	game.blend = accumulator / DELTA
	-- they fly on while the game freezes
	effects:update(frameTime)
	camera:look()
end

-- called in every step while the two touch. x, y is the shortest way for a out of b
function on_collide(dt, shape_a, shape_b, x, y)
	local a, b = shape_a.object, shape_b.object

	-- an earlier collision might have ended the game or killed one of them
	if not game:isRunning() or a.dead or b.dead then return end

	b:collide(a, vector.new(-x, -y))
	a:collide(b, vector.new(x, y))
	game.contacts[#game.contacts + 1] = { a, b }
end

function done_collide(dt, shape_a, shape_b)
	if not game:isRunning() then return end

	-- they don't touch anymore
	shape_b.object:rebound(shape_a.object)
	shape_a.object:rebound(shape_b.object)
end

local function drawBlended(object, draw)
	love.graphics.push()
	love.graphics.translate(object:drawOffset())
	object[draw](object)
	love.graphics.pop()
end

function love.draw()
	canvas:set()
	scenery:draw()
	camera:set()

	level:draw()
	local objects = game:objectsByLayer()
	for _, object in ipairs(objects) do
		if object:isFlashing() then love.graphics.setShader(canvas.white) end
		drawBlended(object, 'draw')
		love.graphics.setShader()
	end
	effects:draw()
	for _, object in ipairs(objects) do
		drawBlended(object, 'drawHealth')
	end
	debugInfo:draw()

	camera:unset()
	hud:draw()
	menu:draw()
	canvas:unset()
end

function love.keypressed(key)
	keyboard:press(key)
end

function love.keyreleased(key)
	keyboard:release(key)
end

function love.mousepressed(x, y, button)
	gamepad:putAway()
	mouse:press(button)
end

function love.mousereleased(x, y, button)
	mouse:release(button)
end

function love.gamepadpressed(joystick, button)
	gamepad:press(joystick, button)
end

function love.gamepadreleased(joystick, button)
	gamepad:release(button)
end

function love.gamepadaxis(joystick, axis, value)
	gamepad:move(joystick, axis, value)
end

function love.joystickremoved(joystick)
	gamepad:remove(joystick)
end

function love.mousemoved()
	gamepad:putAway()
	if menu:isOpen() then menu:point() end
end

function love.focus(f)
	-- pause the game when out of focus. coming back to a running game leaves it on the menu
	if not f then
		game:pause(true)
	elseif game.state ~= 'playing' then
		game:pause(false)
	end
end