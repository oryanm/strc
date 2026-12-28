-- nothing gets through its shield. it turns around to whoever is behind it, but that takes a moment
ShieldCarrier = class('ShieldCarrier', Enemy)
ENEMIES.shield.class = ShieldCarrier

-- how close the cat has to be for it to turn to it, and how long that takes
SHIELD_SIGHT = 300
SHIELD_TURN_TIME = 1

function ShieldCarrier:initialize(kind, x)
	Enemy.initialize(self, kind, x)
	self.turning = 0
end

function ShieldCarrier:update(dt)
	if self:threatSide() == self.direction then
		self.turning = 0
	else
		self.turning = self.turning + dt
		if self.turning > SHIELD_TURN_TIME then
			self.turning = 0
			self.direction = -self.direction
			self.forces[WALK] = vector.new(self.direction * self.kind.force, 0)
		end
	end

	Enemy.update(self, dt)
end

-- which side it wants to face: the cat when it's near and on foot, or else the turtle
function ShieldCarrier:threatSide()
	local x = self.shape:center()
	local threat = game.turtle.shape:center()
	local cat = game.cat.shape:center()
	if not game.cat.locked and math.abs(cat - x) < SHIELD_SIGHT then threat = cat end

	return threat < x and DIRECTION.LEFT or DIRECTION.RIGHT
end

function ShieldCarrier:rebound(otherObject)
	if self:isHostileTo(otherObject) and self:isShieldedFrom(otherObject) then
		self.forces[otherObject.name] = nil
		self.blockTime = game.time
	else
		Enemy.rebound(self, otherObject)
	end
end

-- what counts is where the bullet or the claws come from. they may have gone past it by now
function ShieldCarrier:isShieldedFrom(attacker)
	local x = attacker.startingPosition and attacker.startingPosition.x or (attacker.owner or attacker).shape:center()
	return (x < self.shape:center()) == (self.direction == DIRECTION.LEFT)
end

-- is the player shooting at a shield. the hud explains why that doesn't help
function ShieldCarrier.isAnyBlocking()
	for _, enemy in ipairs(Enemy.all()) do
		if instanceOf(ShieldCarrier, enemy) and enemy.blockTime and game.time - enemy.blockTime < 1.5 then return true end
	end
	return false
end

function ShieldCarrier:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
	local width, height = x2 - x1, y2 - y1

	love.graphics.push()
	love.graphics.translate((x1 + x2) / 2, y1)
	-- it's drawn facing left
	love.graphics.scale(-self.direction, 1)

	love.graphics.setColor(self.kind.color)
	love.graphics.rectangle('fill', -width / 2 + 4, 0, width - 4, height, 4)
	-- a helmet, and an eye above the shield
	love.graphics.setColor(0.45, 0.48, 0.55)
	love.graphics.rectangle('fill', -width / 2 + 2, -4, width, 9, 3)
	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.rectangle('fill', -width / 2 + 7, 7, 3, 4)

	-- the shield flashes when it stops something, and swings away while it turns
	local flash = self.blockTime and game.time - self.blockTime < 0.06
	local swing = 8 * self.turning / SHIELD_TURN_TIME
	love.graphics.setColor(0.25, 0.20, 0.12)
	love.graphics.rectangle('fill', -width / 2 - 7 + swing, 6, 10, height - 6, 3)
	if flash then love.graphics.setColor(1, 1, 1) else love.graphics.setColor(0.80, 0.65, 0.30) end
	love.graphics.rectangle('fill', -width / 2 - 5 + swing, 8, 6, height - 10, 2)
	love.graphics.pop()

	love.graphics.setColor(1, 1, 1)
end
