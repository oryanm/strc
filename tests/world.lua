-- the real game without a window, and shortcuts to set up a scene in it
local source = love.filesystem.getSource() .. '/../source/'
package.path = source .. '?.lua;' .. source .. '?/init.lua;' .. package.path

local function silent() return setmetatable({}, { __index = function() return function() end end }) end
love.graphics = silent()
dofile(source .. 'main.lua')
for name, value in pairs(speakers) do if type(value) == 'function' then speakers[name] = function() end end end
speakers.sound = silent()
menu.open = function() end
-- what there would be to see, by kind
local bursts = {}
effects.burst = function(_, kind, _, _, count) bursts[kind] = (bursts[kind] or 0) + count end

-- frame: what the game does before it draws, with however many steps are due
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

-- the debug level with the cat on the turtle. number: the level which says what the cat fights with, 1 without it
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

-- the debug level with the cat on a turtle that is as fast as it gets
function world.rush()
	local cat = world.ride()
	world.step(math.ceil((RUN_DELAY + RUN_GAIN) / DELTA) + 5)
	assert(game.turtle.pace == 1, 'the turtle should be fast')
	return cat
end

-- the debug level with the cat on the ground, that far from the middle of the turtle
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

-- the real level, at the moment its boss comes in. the cat is on the turtle. returns the cat and the boss
function world.boss(number)
	world.ride(number)
	level.endless = false
	local x = level.waves[#level.waves - 1].ends
	level:startWave(#level.waves - 1)
	game.turtle:moveTo(x, select(2, game.turtle.shape:center()))
	game.cat:moveTo(x, game:groundLevel() - 140)
	-- the boss comes in from the edge of the screen
	camera:positionCamera()
	world.step(30)
	assert(level.boss and game.cat.locked, 'the boss should be here')
	return game.cat, level.boss
end

function world.enemy(kind, x, altitude)
	return (ENEMIES[kind].class or Enemy):new(kind, x - ENEMIES[kind].width / 2, altitude)
end

-- one that doesn't do anything by itself
function world.dummy(kind, x, altitude)
	local enemy = world.enemy(kind, x, altitude)
	enemy.update = function() end
	enemy.damage, enemy.knockback = 0, 0
	return enemy
end

-- a gamepad that remembers how strong it rumbled
function world.pad()
	return { rumbled = 0, setVibration = function(self, strength) self.rumbled = math.max(self.rumbled, strength) end }
end

-- fires from the gun at a point in the level
function world.shoot(x, y)
	local gun = game.cat.weapons.long
	return Projectile:new(gun, vector.new(x, y), game.collider:addPoint(gun:muzzle():unpack()))
end

-- what the turtle loses to every hit from now on
function world.recordHits(object)
	local hits, takeHit = {}, object.takeHit
	object.takeHit = function(self, damage, ...)
		if damage > 0 then hits[#hits + 1] = damage end
		return takeHit(self, damage, ...)
	end
	return hits
end

-- how many particles of each kind come out while it runs
function world.recordBursts(run)
	bursts = {}
	run()
	return bursts
end

-- how many of the next steps the game stands still for
function world.countFrozen(limit)
	local frozen = 0
	for _ = 1, limit do
		local before = game.time
		world.step()
		if game.time == before then frozen = frozen + 1 end
	end
	return frozen
end

-- how many steps until it's true, or nil
function world.stepsUntil(limit, condition)
	for i = 1, limit do
		world.step()
		if condition() then return i end
	end
end
