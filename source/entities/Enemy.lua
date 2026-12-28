-- force: how hard it pushes forward. friction with earth turns it into a steady speed
-- topSpeed: for enemies without friction to slow them down
-- altitude: how high above earth it flies. every enemy picks its own between the lowest and the highest
ENEMIES =
{
	grunt = { width = 20, height = 20, health = 50, damage = 10, force = 1000, color = { 0.80, 0.27, 0.22 } },
	runner = { width = 16, height = 26, health = 20, damage = 5, force = 2800, color = { 0.95, 0.62, 0.15 } },
	pig = { width = 32, height = 22, health = 30, damage = 10, force = 1000, topSpeed = 130, altitude = { 30, 400 }, color = { 0.96, 0.62, 0.70 } }
}

-- how far from the turtle's center a flying enemy ends its dive
DIVE_DISTANCE = 170

Enemy = class('Enemy', LivingObject)
Enemy.sequence = 0

function Enemy.count()
	local count = 0
	for _, object in pairs(game.objects) do
		if instanceOf(Enemy, object) then count = count + 1 end
	end
	return count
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
		self:takeHit(otherObject.damage)
		if self.dead then otherObject:onKill(self) end
	end
end

function Enemy:die()
	game.kills = game.kills + 1
	LivingObject.die(self)
end

function Enemy:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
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

	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.rectangle('fill', x1 + 4, y1 + 5, 3, 4)
	love.graphics.setColor(1, 1, 1)
end
