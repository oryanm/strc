-- an armoured enemy which stops the turtle, and fights back when the cat comes down to claw it.
-- it aims at the cat, charges, and is dizzy afterwards. that's when it's safe to get close
Tank = class('Tank', Enemy)
ENEMIES.tank.class = Tank

-- how close the cat has to be for the tank to go after it
TANK_SIGHT = 240

-- time: how long it lasts, before the next one. force: how hard it pushes forward
-- damage and knockback: what happens to whoever touches it
TANK_STATES =
{
	walk = { force = 800, damage = 12 },
	aim = { time = 0.55, next = 'charge', force = 0, damage = 0 },
	charge = { time = 0.6, next = 'dizzy', force = 9000, damage = 20, knockback = 0 },
	-- pleased with itself after hitting the cat
	proud = { time = 0.7, next = 'walk', force = 0, damage = 0 },
	dizzy = { time = 1.8, next = 'walk', force = 0, damage = 0, knockback = 0 }
}

-- running into the shell hurts. the cat also needs time to come down from the turtle
DIZZY_FROM_SHELL = 2.5

-- what other enemies get when they're in the way of a charge
TRAMPLE_DAMAGE = 50

function Tank:initialize(kind, x)
	Enemy.initialize(self, kind, x)
	-- how many plates it has left. until they're gone most hits hardly do anything
	self.armour = self.kind.armour
	self.maxSpeed = vector.new(430, MAX_SPEED.y)
	self:enter('walk')
end

function Tank:enter(state, time)
	self.state = state
	self.stateTime = time or TANK_STATES[state].time or 0
	self.damage = TANK_STATES[state].damage
	self.knockback = TANK_STATES[state].knockback

	if state == 'walk' then
		self.direction = DIRECTION.LEFT
	elseif state == 'aim' then
		self.direction = game.cat.shape:center() < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT
	elseif state == 'charge' then
		-- whoever this charge has already run over
		self.trampled = {}
	end
	self.forces[WALK] = vector.new(self.direction * TANK_STATES[state].force, 0)
end

function Tank:update(dt)
	self.stateTime = self.stateTime - dt

	if self.state == 'walk' then
		if self:seesCat() then self:enter('aim') end
	elseif self.stateTime <= 0 then
		self:enter(TANK_STATES[self.state].next)
	end

	if self.state == 'charge' then self:trample() end

	-- it holds still for the claws, but the cat can't reach it from its back
	if self.state == 'dizzy' then
		self.knockback = self:carriesCat() and 0.6 or 0
	end

	Enemy.update(self, dt)
end

function Tank:trample()
	for _, enemy in ipairs(Enemy.all()) do
		if enemy ~= self and not self.trampled[enemy] and self:touches(enemy) then
			self.trampled[enemy] = true
			enemy:takeHit(TRAMPLE_DAMAGE, 'trample')
		end
	end
end

-- it can't reach the cat on top of the turtle
function Tank:seesCat()
	return not game.cat.locked and math.abs(game.cat.shape:center() - self.shape:center()) < TANK_SIGHT
end

function Tank:carriesCat()
	local x1, _, x2, feet = game.cat.shape:bbox()
	local left, top, right = self.shape:bbox()
	return x2 > left and x1 < right and feet < top + 15
end

function Tank:collide(otherObject)
	Enemy.collide(self, otherObject)
	if self.state ~= 'charge' then return end

	if otherObject == game.cat then
		game.cat:takeHit(self.damage)
		-- that might have killed it
		if game.cat then game.cat:throw(self.direction) end
		-- it only gets dizzy when it misses
		self:enter('proud')
	elseif otherObject == game.turtle then
		game.turtle:takeHit(self.damage)
		-- the turtle might have just died
		if not self.dead then self:enter('dizzy', DIZZY_FROM_SHELL) end
	end
end

-- the cat is too light to push it, except with its claws
function Tank:calculateBump(otherObject)
	if otherObject == game.cat then return vector.new() end
	return Enemy.calculateBump(self, otherObject)
end

-- a pounce or another tank always tears a plate off. the claws only get hold of one while it's dizzy
function Tank:takeHit(damage, attackKind)
	local getsThrough = attackKind == 'pounce' or attackKind == 'trample' or (attackKind == 'claws' and self.state == 'dizzy')

	if self.armour > 0 then
		self.clankTime = game.time
		if getsThrough then
			self.armour = self.armour - 1
		else
			damage = damage * 0.1
		end
	end

	-- which also clears its head, so there's only time for one hit
	if getsThrough and self.state == 'dizzy' then self:enter('walk') end

	Enemy.takeHit(self, damage)
end

function Tank:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
	local width, height = x2 - x1, y2 - y1
	-- the feet stay on the ground when it leans
	local lean = 0
	if self.state == 'aim' then
		lean = 0.18 + 0.03 * math.sin(self.stateTime * 90)
	elseif self.state == 'charge' then
		lean = -0.12
	end

	love.graphics.push()
	love.graphics.translate((x1 + x2) / 2, y2)
	-- it's drawn facing left
	love.graphics.scale(-self.direction, 1)
	love.graphics.shear(-lean, 0)
	self:drawBody(-width / 2, -height, width, height)
	love.graphics.pop()

	if self.state == 'aim' then
		self:drawWarning((x1 + x2) / 2, y1 - 18)
	elseif self.state == 'dizzy' then
		self:drawStars((x1 + x2) / 2, y1 - 16)
	end
	love.graphics.setColor(1, 1, 1)
end

function Tank:drawBody(x, y, width, height)
	love.graphics.setColor(self.kind.color)
	love.graphics.rectangle('fill', x, y, width, height, 4)

	-- a horn
	love.graphics.setColor(0.95, 0.92, 0.80)
	love.graphics.polygon('fill', x, y + 18, x, y + 32, x - 18, y + 14)

	-- one plate for every hit it still takes. they flash when something bounces off
	local flash = self.clankTime and game.time - self.clankTime < 0.05
	local plate = (width - 12) / self.kind.armour
	for i = 1, self.armour do
		local left = x + width - i * plate
		love.graphics.setColor(0.25, 0.28, 0.32)
		love.graphics.rectangle('fill', left, y - 5, plate - 1, height - 4, 5)
		if flash then love.graphics.setColor(1, 1, 1) else love.graphics.setColor(0.58, 0.64, 0.70) end
		love.graphics.rectangle('fill', left + 2, y - 3, plate - 5, height - 8, 4)
	end

	-- the eye is red when it's after the cat
	if self.state == 'aim' or self.state == 'charge' then
		love.graphics.setColor(1, 0.15, 0.10)
		love.graphics.circle('fill', x + 6, y + 9, 4)
	else
		love.graphics.setColor(0.1, 0.1, 0.1)
		love.graphics.rectangle('fill', x + 4, y + 7, 3, 4)
	end
end

-- a big exclamation mark standing on x, y
function Tank:drawWarning(x, y)
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.polygon('fill', x - 8, y - 36, x + 8, y - 36, x + 5, y - 10, x - 5, y - 10)
	love.graphics.circle('fill', x, y - 3, 6)
	love.graphics.setColor(1, 0.25, 0.15)
	love.graphics.polygon('fill', x - 6, y - 34, x + 6, y - 34, x + 3, y - 12, x - 3, y - 12)
	love.graphics.circle('fill', x, y - 3, 4)
end

function Tank:drawStars(x, y)
	love.graphics.setColor(1, 0.90, 0.30)
	for i = 0, 2 do
		local angle = game.time * 6 + i * 2 * math.pi / 3
		local starX, starY = x + 20 * math.cos(angle), y + 5 * math.sin(angle)
		love.graphics.polygon('fill', starX - 4, starY, starX, starY - 4, starX + 4, starY, starX, starY + 4)
	end
end
