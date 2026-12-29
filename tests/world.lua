local source = love.filesystem.getSource() .. '/../source/'
package.path = source .. '?.lua;' .. source .. '?/init.lua;' .. package.path

local function silent() return setmetatable({}, { __index = function() return function() end end }) end
love.graphics = silent()
dofile(source .. 'main.lua')
for name, value in pairs(speakers) do if type(value) == 'function' then speakers[name] = function() end end end
speakers.sound = silent()
menu.open = function() end
local bursts = {}
effects.burst = function(_, kind, _, _, count) bursts[kind] = (bursts[kind] or 0) + count end

setmetatable(camera, { __index = function(_, key)
	if key == 'viewX' or key == 'viewY' then
		error('the game reads camera.' .. key .. ', which shakes. use camera._' .. key:sub(-1):lower() .. ' outside of drawing', 2)
	end
end })
local update = game.update
function game:update(dt)
	local viewX, viewY = camera.viewX, camera.viewY
	camera.viewX, camera.viewY = nil, nil
	update(self, dt)
	camera.viewX, camera.viewY = viewX, viewY
end

world = { aim = vector.new(480, 300), frame = love.update }
mouse.getPosition = function() return world.aim end

function world.step(count)
	for _ = 1, count or 1 do
		game:update(DELTA)
		camera:positionCamera()
	end
end

function world.x(object) return (object.shape:center()) end

function world.heightOf(object)
	local _, _, _, bottom = object.shape:bbox()
	return game:groundLevel() - bottom
end

function world.ride(number)
	if game.state ~= 'stopped' then game:stop() end
	level.endless = true
	level:choose(number or 1)
	game:start()
	game.cat:moveTo(world.x(game.turtle), game:groundLevel() - 140)
	world.step(40)
	assert(game.cat.locked, 'the cat should be on the turtle')
	return game.cat
end

function world.rush()
	local cat = world.ride()
	world.step(math.ceil((RUN_DELAY + RUN_GAIN) / DELTA) + 5)
	assert(game.turtle.pace == 1, 'the turtle should be fast')
	return cat
end

function world.walk(distance, number)
	local cat = world.ride(number)
	cat:moveRight()
	cat:afterMoveRight()
	world.step(60)
	cat:moveTo(world.x(game.turtle) + distance, game:groundLevel() - 34)
	cat.speed = vector.new()
	world.step(40)
	assert(not cat.locked and world.heightOf(cat) < 1, 'the cat should be on the ground')
	return cat
end

function world.boss(number)
	world.ride(number)
	level.endless = false
	local x = level.waves[#level.waves - 1].ends
	level:startWave(#level.waves - 1)
	game.turtle:moveTo(x, select(2, game.turtle.shape:center()))
	game.cat:moveTo(x, game:groundLevel() - 140)
	camera:positionCamera()
	world.step(30)
	assert(level.boss and game.cat.locked, 'the boss should be here')
	return game.cat, level.boss
end

function world.enemy(kind, x, altitude)
	return (ENEMIES[kind].class or Enemy):new(kind, x - ENEMIES[kind].width / 2, altitude)
end

function world.dummy(kind, x, altitude)
	local enemy = world.enemy(kind, x, altitude)
	enemy.update = function() end
	enemy.damage, enemy.knockback = 0, 0
	return enemy
end

function world.pad()
	return { rumbled = 0, setVibration = function(self, strength) self.rumbled = math.max(self.rumbled, strength) end }
end

function world.shoot(x, y)
	local gun = game.cat.weapons.long
	return Projectile:new(gun, vector.new(x, y), game.collider:addPoint(gun:muzzle():unpack()))
end

function world.recordHits(object)
	local hits, takeHit = {}, object.takeHit
	object.takeHit = function(self, damage, ...)
		if damage > 0 then hits[#hits + 1] = damage end
		return takeHit(self, damage, ...)
	end
	return hits
end

function world.recordBursts(run)
	bursts = {}
	run()
	return bursts
end

function world.countFrozen(limit)
	local frozen = 0
	for _ = 1, limit do
		local before = game.time
		world.step()
		if game.time == before then frozen = frozen + 1 end
	end
	return frozen
end

function world.stepsUntil(limit, condition)
	for i = 1, limit do
		world.step()
		if condition() then return i end
	end
end
