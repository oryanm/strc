LivingObject = class("LivingObject", GameObject)

function LivingObject:initialize(name, shape)
	GameObject.initialize(self, name, shape)
	-- a living object has hp, dp and a direction in life
	self:setHealth(50)
	-- only counts in the debug level, where the cat and the turtle go on
	self.deaths = 0
	self.damage = 10
	self.direction = DIRECTION.LEFT
	self.forces[GRAVITY] = FORCES.GRAVITY
	self.weapons = {}
end

function LivingObject:setHealth(health)
	self.health = health
	self.maxHealth = health
end

function LivingObject:update(dt)
	-- calculate acceleration
	local acceleration = self:calculateAcceleration()
	-- calculate new speed
	self.speed = self:calculateSpeed(dt, acceleration)
	-- move to new position
	self:move(self:calculatePositionDelta(dt, acceleration))
end

function LivingObject:calculateAcceleration()
	local acceleration = vector.new()

	for k, force in pairs(self.forces) do
		acceleration = acceleration + force
	end

	return acceleration
end

function LivingObject:calculatePositionDelta(dt, acceleration)
	return self.speed * dt + (acceleration * dt * dt)/2
end

function LivingObject:calculateSpeed(dt, acceleration)
	-- (s = s + a*t) and s is in [-max s, max s]
	return math.clampv(self.speed + acceleration * dt, -self.maxSpeed, self.maxSpeed)
end

function LivingObject:move(vector)
	GameObject.move(self, vector)
	local x, y = vector:unpack()

	-- move all attached objects as well
	for _, v in pairs(self.weapons) do
		v.shape:move(x, y)
	end
end

function LivingObject:attack()
	if self.weapon ~= nil then
		self.weapon:attack()
	end
end

function LivingObject:afterAttack()
	if self.weapon ~= nil then
		self.weapon:afterAttack()
	end
end

function LivingObject:takeHit(damage)
	if self.dead or damage == 0 then return end
	self.health = self.health - damage
	self.hurtTime = game.time
	speakers:hitSound()

	if self.health < 1 then
		self:die()
	end
end

function LivingObject:isFlashing()
	return self.hurtTime ~= nil and game.time - self.hurtTime < FLASH_TIME
end

function LivingObject:revive()
	self.health = self.maxHealth
	self.deaths = self.deaths + 1
end

function LivingObject:die()
	self:destroy()
	speakers:deathSound()
end

-- get out of something solid. returns the side of it that self is on
function LivingObject:collide(otherObject, push)
	self.forces[otherObject.name] = nil

	if math.abs(push.x) > math.abs(push.y) then
		self:move(push)
		-- hitting a side doesn't stop a jump or a fall
		if self.speed.x * push.x < 0 then self.speed.x = -RESTITUTION * self.speed.x end
		return push.x > 0 and "RIGHT" or "LEFT"
	end

	self.speed = vector.new(self.speed.x * SURFACE_FRICTION, 0)
	if push.y > 0 then return "DOWN" end

	-- staying in it by half a pixel keeps the contact. without that self would stutter
	if push.y < -0.5 then self:move(vector.new(push.x, push.y + 0.5)) end
	self.forces[otherObject.name] = FORCES.EARTH
	return "UP"
end

function LivingObject:rebound(otherObject)
	self.forces[otherObject.name] = nil
end

-- attacker hits self
function LivingObject:suffer(attacker)
	self:bump(attacker)
	self:takeHit(attacker.damage, attacker.attackKind)
end

-- throw self away from whoever hits it
function LivingObject:bump(attacker)
	local away = self.shape:center() < attacker.shape:center() and -1 or 1
	local bump = BUMP_SPEED * (attacker.knockback or 1)
	-- only off the ground, or whoever runs along with self would lift it higher and higher
	self.speed = self.speed + vector.new(away * bump.x, self.forces[EARTH] and bump.y or 0)
end

function LivingObject:drawHealth()
	local x1, y1, x2 = self.shape:bbox()
	self:drawHealthBar(x1, y1 - 9, x2 - x1)
end

function LivingObject:drawHealthBar(x, y, width)
	local ratio = math.clamp(self.health / self.maxHealth, 0, 1)
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.rectangle('fill', x - 1, y - 1, width + 2, 6)
	love.graphics.setColor(math.min(1, 2 - 2 * ratio), math.min(0.85, 2 * ratio), 0.15)
	love.graphics.rectangle('fill', x, y, width * ratio, 4)
	love.graphics.setColor(1, 1, 1)
end

function LivingObject:destroy()
	self.dead = true

	for _, v in pairs(self.weapons) do
		v:destroy()
	end

	GameObject.destroy(self)
end