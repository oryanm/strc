-- force: how hard it pushes forward. friction with earth turns it into a steady speed
-- topSpeed: for enemies without friction to slow them down
-- altitude: how high above earth it flies. every enemy picks its own between the lowest and the highest
-- pack: how many come at once
-- armour: how many hits of the claws it takes to break it. until then bullets hardly do anything
-- blocks: the turtle can't walk past it
-- steady: how much of a bump it feels, knockback: how much of a bump it gives
-- drop: the chance that it leaves something behind
ENEMIES =
{
	grunt = { width = 20, height = 20, health = 50, damage = 10, force = 1000, drop = 0.1, color = { 0.80, 0.27, 0.22 } },
	runner = { width = 16, height = 26, health = 20, damage = 5, force = 2800, drop = 0.1, color = { 0.95, 0.62, 0.15 } },
	pig = { width = 32, height = 22, health = 30, damage = 10, force = 1000, topSpeed = 130, altitude = { 30, 400 }, drop = 0.1, color = { 0.96, 0.62, 0.70 } },
	rat = { width = 16, height = 10, health = 10, damage = 2, force = 2200, pack = 8, knockback = 0.3, drop = 0.03, color = { 0.86, 0.80, 0.90 } },
	tank = { width = 58, height = 52, health = 200, damage = 12, force = 800, armour = 3, blocks = true, steady = 0.2, drop = 1, color = { 0.50, 0.36, 0.26 } }
}

-- how far from the turtle's center a flying enemy ends its dive
DIVE_DISTANCE = 170

Enemy = class('Enemy', LivingObject)
Enemy.sequence = 0

function Enemy.all()
	local enemies = {}
	for _, object in pairs(game.objects) do
		if instanceOf(Enemy, object) then enemies[#enemies + 1] = object end
	end
	return enemies
end

-- how crowded it is. a pack counts as one enemy
function Enemy.crowd()
	local crowd = 0
	for _, enemy in ipairs(Enemy.all()) do crowd = crowd + 1 / (enemy.kind.pack or 1) end
	return crowd
end

function Enemy.spawn(kind)
	local x = camera._x + game:screenWidth() + 60
	for i = 1, ENEMIES[kind].pack or 1 do
		Enemy:new(kind, x)
		x = x + ENEMIES[kind].width * (0.7 + math.random())
	end
end

function Enemy:initialize(kind, x)
	Enemy.sequence = Enemy.sequence + 1
	self.kind = ENEMIES[kind]
	self.altitude = self.kind.altitude and math.random(unpack(self.kind.altitude)) or 0
	LivingObject.initialize(self, 'Enemy#' .. Enemy.sequence, game.collider:addRectangle(
		x or camera._x + game:screenWidth() + 60,
		game:groundLevel() - self.altitude - self.kind.height,
		self.kind.width, self.kind.height))
	game.collider:addToGroup('Enemies', self.shape)

	self:setHealth(self.kind.health)
	self.damage = self.kind.damage
	self.armour = self.kind.armour or 0
	self.knockback = self.kind.knockback
	self.team = TEAMS.DARKSIDE
	self.forces[WALK] = vector.new(self.direction * self.kind.force, 0)

	if self.kind.altitude then
		self.forces[GRAVITY] = nil
		self.maxSpeed = vector.new(self.kind.topSpeed, MAX_SPEED.y)
	end
end

function Enemy:update(dt)
	if self.kind.altitude then
		self.forces[FLY] = self:calculateFlyingForce()
	end

	LivingObject.update(self, dt)

	-- it can't come back from here
	local _, top, right = self.shape:bbox()
	if right < camera._x - 100 or top > game:mapHeight() then
		self:destroy()
	end
end

-- a spring which holds the enemy at its altitude, and then on a slope down to the turtle.
-- the higher it flies the sooner it dives
function Enemy:calculateFlyingForce()
	local x, y = self.shape:center()
	local turtleX, turtleY = game.turtle.shape:center()
	local cruise = game:groundLevel() - self.altitude - self.kind.height / 2
	local dive = turtleY - math.max(math.abs(x - turtleX) - DIVE_DISTANCE, 0)
	local target = math.max(cruise, dive)

	return vector.new(0, (target - y) * 30 - self.speed.y * 8)
end

function Enemy:collide(otherObject)
	LivingObject.collide(self, otherObject)
	local f

	if otherObject == game.earth then
		-- add earth force to counter gravity
		f = FORCES.EARTH
	elseif self:isHostileTo(otherObject) then
		f = self:calculateBump(otherObject)
	end

	-- apply otherObject's force on self
	self.forces[otherObject.name] = f
end

function Enemy:rebound(otherObject)
	self.forces[otherObject.name] = nil
	if self:isHostileTo(otherObject) and not self.dead then
		self:takeHit(otherObject.damage, otherObject.breaksArmour)
	end
end

function Enemy:takeHit(damage, breaksArmour)
	if self.armour > 0 then
		self.clankTime = game.time
		if breaksArmour then
			self.armour = self.armour - 1
		else
			damage = damage * 0.1
		end
	end

	LivingObject.takeHit(self, damage)
end

function Enemy:calculateBump(otherObject)
	return LivingObject.calculateBump(self, otherObject) * (self.kind.steady or 1)
end

function Enemy:die()
	game.kills = game.kills + 1
	local x, y = self.shape:center()
	LivingObject.die(self)

	if math.random() < self.kind.drop then
		Drop:new(math.random() < 0.65 and 'heart' or 'power', x, y)
	end
end

function Enemy:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
	-- rats are drawn a bit bigger than they are, or they'd be hard to see
	if self.kind.pack then x1, y1, x2 = x1 - 2, y1 - 3, x2 + 2 end
	local width, height = x2 - x1, y2 - y1

	love.graphics.setColor(self.kind.color)
	love.graphics.rectangle('fill', x1, y1, width, height, 4)

	if self.kind.altitude then
		-- snout and a flapping wing
		love.graphics.rectangle('fill', x1 - 5, y1 + 9, 8, 8, 2)
		love.graphics.setColor(1, 1, 1)
		love.graphics.polygon('fill', x1 + 14, y1 + 8, x1 + 26, y1 + 8,
			x1 + 28, y1 + 8 + 16 * math.sin(game.time * 18))
	end

	if self.kind.pack then
		-- an ear and a tail
		love.graphics.circle('fill', x1 + 9, y1, 4)
		love.graphics.setLineWidth(2)
		love.graphics.setColor(0.90, 0.55, 0.60)
		love.graphics.line(x2, y2 - 3, x2 + 6, y2 - 7, x2 + 12, y2 - 5)
		love.graphics.setLineWidth(1)
	end

	if self.kind.armour then
		-- a horn
		love.graphics.setColor(0.95, 0.92, 0.80)
		love.graphics.polygon('fill', x1, y1 + 18, x1, y1 + 30, x1 - 14, y1 + 16)
		self:drawArmour(x1, y1, width, height)
	end

	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.rectangle('fill', x1 + 4, y1 + (self.kind.eye or 5), 3, 4)
	love.graphics.setColor(1, 1, 1)
end

-- whoever comes in a pack dies from a single hit
function Enemy:drawHealth()
	if not self.kind.pack then LivingObject.drawHealth(self) end
end

-- one plate for every hit it still takes. they flash when something bounces off
function Enemy:drawArmour(x, y, width, height)
	local flash = self.clankTime and game.time - self.clankTime < 0.05
	local plate = (width - 12) / self.kind.armour

	for i = 1, self.armour do
		local left = x + width - i * plate
		love.graphics.setColor(0.25, 0.28, 0.32)
		love.graphics.rectangle('fill', left, y - 5, plate - 1, height - 4, 5)
		if flash then love.graphics.setColor(1, 1, 1) else love.graphics.setColor(0.58, 0.64, 0.70) end
		love.graphics.rectangle('fill', left + 2, y - 3, plate - 5, height - 8, 4)
	end
end
