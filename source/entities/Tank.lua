Tank = class('Tank', Enemy)
ENEMIES.tank.class = Tank

TANK_SIGHT = 240

-- time: how long it lasts, next: the state after that. force: how hard it pushes forward
-- damage and knockback: what happens to whoever touches it
TANK_STATES =
{
	walk = { force = 800, damage = 12 },
	aim = { time = 0.55, next = 'charge', force = 0, damage = 0 },
	charge = { time = 0.6, next = 'dizzy', force = 9000, damage = 20, knockback = 0 },
	proud = { time = 0.7, next = 'walk', force = 0, damage = 0 },
	dizzy = { time = 1.8, next = 'walk', force = 0, damage = 0, knockback = 0 }
}

DIZZY_FROM_SHELL = 2.5

TRAMPLE_DAMAGE = 50

function Tank:initialize(kind, x)
	Enemy.initialize(self, kind, x)
	self.armour = self.kind.armour
	self.maxSpeed = vector.new(430, MAX_SPEED.y)
	self:enter('walk')
end

function Tank:enter(state, time)
	self.state = state
	self.stateTime = time or TANK_STATES[state].time or 0
	self.damage = TANK_STATES[state].damage
	self.knockback = TANK_STATES[state].knockback
	self.nextBite = 0

	if state == 'walk' then
		self.direction = DIRECTION.LEFT
	elseif state == 'aim' then
		self.direction = game.cat.shape:center() < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT
	elseif state == 'charge' then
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

function Tank:seesCat()
	return not game.cat.locked and math.abs(game.cat.shape:center() - self.shape:center()) < TANK_SIGHT
end

function Tank:strike(otherObject)
	local charging = self.state == 'charge'
	Enemy.strike(self, otherObject)
	if not charging or self.dead then return end

	if otherObject == game.cat then
		game.cat:throw(self.direction)
		self:enter('proud')
	elseif otherObject == game.turtle then
		self:enter('dizzy', DIZZY_FROM_SHELL)
		game:shake(TANK_SHAKE)
		local x, y = self.shape:center()
		effects:sparks(x + self.direction * self.kind.width / 2, y, 16)
	end
end

function Tank:bump(attacker)
	if attacker ~= game.cat then Enemy.bump(self, attacker) end
end

function Tank:takeHit(damage, attackKind)
	local getsThrough = attackKind == 'pounce' or attackKind == 'trample'
		or ((attackKind == 'claws' or attackKind == 'hammer') and self.state == 'dizzy')

	if self.armour > 0 then
		self.clankTime = game.time
		if getsThrough or attackKind == 'hammer' then self.armour = self.armour - 1 end
		if not getsThrough then damage = damage * 0.1 end
	end

	if getsThrough and self.state == 'dizzy' then self:enter('walk') end

	Enemy.takeHit(self, damage)
end

function Tank:isFlashing()
	return Enemy.isFlashing(self) and self.clankTime ~= self.hurtTime
end

function Tank:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
	local width, height = x2 - x1, y2 - y1
	local lean = 0
	if self.state == 'aim' then
		lean = 0.18 + 0.03 * math.sin(self.stateTime * 90)
	elseif self.state == 'charge' then
		lean = -0.12
	end

	love.graphics.push()
	love.graphics.translate((x1 + x2) / 2, y2)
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

	love.graphics.setColor(0.95, 0.92, 0.80)
	love.graphics.polygon('fill', x, y + 18, x, y + 32, x - 18, y + 14)

	local flash = self.clankTime and game.time - self.clankTime < 0.05
	local plate = (width - 12) / self.kind.armour
	for i = 1, self.armour do
		local left = x + width - i * plate
		love.graphics.setColor(0.25, 0.28, 0.32)
		love.graphics.rectangle('fill', left, y - 5, plate - 1, height - 4, 5)
		if flash then love.graphics.setColor(1, 1, 1) else love.graphics.setColor(0.58, 0.64, 0.70) end
		love.graphics.rectangle('fill', left + 2, y - 3, plate - 5, height - 8, 4)
	end

	if self.state == 'aim' or self.state == 'charge' then
		love.graphics.setColor(1, 0.15, 0.10)
		love.graphics.circle('fill', x + 6, y + 9, 4)
	else
		love.graphics.setColor(0.1, 0.1, 0.1)
		love.graphics.rectangle('fill', x + 4, y + 7, 3, 4)
	end
end
