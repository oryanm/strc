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
require('debugInfo')
require('keyboard')
require('mouse')
require('speakers')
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
require('entities.Explosion')
require('entities.Weapon')
require('entities.MeleeWeapon')
require('entities.Gun')
require('entities.Projectile')
require('entities.Drop')
require('spawner')

function love.load()
	-- LOVE stopped seeding math.random itself after 0.8
	math.randomseed(os.time())

	cati = love.graphics.newImage(IMAGE_RESOURCES_PATH .. "cat5.png")
	pointer = love.graphics.newImage(IMAGE_RESOURCES_PATH .. "pointer.png")
	turtlei = love.graphics.newImage(IMAGE_RESOURCES_PATH .. "turtle.png")

	speakers:load()
	canvas:load()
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

		camera:positionCamera(20, 50)

		accumulator = accumulator - DELTA
	end
end

function on_collide(dt, shape_a, shape_b)
	-- an earlier collision might have ended the game
	if not game:isRunning() then return end

	-- collide the two objects with each other
	shape_b.object:collide(shape_a.object)
	shape_a.object:collide(shape_b.object)
end

function done_collide(dt, shape_a, shape_b)
	if not game:isRunning() then return end

	-- rebound the two objects from each other
	shape_b.object:rebound(shape_a.object)
	shape_a.object:rebound(shape_b.object)
end

function love.draw()
	canvas:set()
	scenery:draw()
	camera:set()

	level:draw()
	for _, object in pairs(game.objects) do
		object:draw()
	end
	for _, object in pairs(game.objects) do
		object:drawHealth()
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
	mouse:press(button)
end

function love.mousereleased(x, y, button)
	mouse:release(button)
end

function love.mousemoved()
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