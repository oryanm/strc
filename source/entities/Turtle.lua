Turtle = class('Turtle', LivingObject)

HEAD_SAFE_DISTANCE = 130

function Turtle:initialize(shape)
	local points = {}
	for _, point in ipairs(turtleBody.outline) do
		points[#points + 1] = 150 + point.x
		points[#points + 1] = 400 - point.y
	end
	LivingObject.initialize(self, 'Turtle', shape or game.collider:addPolygon(unpack(points)))
	self.direction = DIRECTION.RIGHT
	self:setHealth(1000)
	self.damage = 1
	self.team = TEAMS.GOODSIDE
	self.layer = 1
	self.headOut = 1
	self.clearTime = 0
	self.pace = 0
	self.running = false
end

function Turtle:update(dt)
	self:gainPace(dt)
	LivingObject.update(self, dt)
	local hides = self:isThreatened() and not self.running
	self.headOut = math.clamp(self.headOut + (hides and -8 or 1.5) * dt, 0, 1 + 0.25 * self.pace)
	if self.running then self:kickUpDust(dt) end
end

function Turtle:gainPace(dt)
	if not self.forces[WALK] or self:isBlocked() or self:countClingers() > 0 then return self:losePace(1) end

	self.clearTime = self.clearTime + dt
	if self.clearTime > RUN_DELAY then self.pace = math.min(self.pace + dt / RUN_GAIN, 1) end
	if self.pace == 1 then self.running = true end
end

function Turtle:losePace(amount)
	self.clearTime = 0
	self.pace = math.max(self.pace - amount, 0)
	if self.pace == 0 then self.running = false end
end

function Turtle:runOver(enemy)
	local x, y = enemy.shape:center()
	if not self.running or not enemy.kind.crush or x < self.shape:center() then return false end

	self:losePace(enemy.kind.crush)
	game:shake(CRUSH_SHAKE)
	effects:dust(x, game:groundLevel(), 4)
	enemy:die()
	return true
end

function Turtle:takeHit(damage)
	if damage > 0 then self:losePace(1) end
	LivingObject.takeHit(self, damage)
end

function Turtle:kickUpDust(dt)
	self.dustTime = (self.dustTime or 0) - dt
	if self.dustTime > 0 then return end
	self.dustTime = 0.08
	local left, _, right = self.shape:bbox()
	effects:dust(left + 20, game:groundLevel(), 2)
	effects:dust(right - 50, game:groundLevel(), 1)
end

function Turtle:isThreatened()
	local left, _, right = self.shape:bbox()
	for _, enemy in ipairs(Enemy.all()) do
		local enemyLeft, _, enemyRight = enemy.shape:bbox()
		if enemyRight > left - HEAD_SAFE_DISTANCE and enemyLeft < right + HEAD_SAFE_DISTANCE then return true end
	end
	return false
end

function Turtle:draw()
	local x = self.shape:center()
	local _, _, _, bottom = self.shape:bbox()
	turtleBody.draw(x, bottom, x + self:drawOffset(), self.headOut, game.time)
end

function Turtle:isFlashing()
	return false
end

function Turtle:heal(amount)
	self.health = math.min(self.health + amount, self.maxHealth)
end

function Turtle:isBlocked()
	local left, _, right = self.shape:bbox()

	for _, object in pairs(game.objects) do
		if instanceOf(Enemy, object) and object.kind.blocks then
			local otherLeft = object.shape:bbox()
			if otherLeft > left and otherLeft < right + 40 then return true end
		end
	end

	return false
end

function Turtle:countClingers()
	local count = 0
	for _, object in pairs(game.objects) do
		if instanceOf(Clinger, object) and object.latched then count = count + 1 end
	end
	return count
end

function Turtle:calculatePositionDelta(dt, acceleration)
	local delta = LivingObject.calculatePositionDelta(self, dt, acceleration)
	delta.x = delta.x * (1 + (RUN_SPEED - 1) * self.pace) / (1 + CLINGER_WEIGHT * self:countClingers())
	if self:isBlocked() then
		self.speed.x = math.min(self.speed.x, 0)
		delta.x = math.min(delta.x, 0)
	end
	return delta
end

function Turtle:drawHealth()
	local x1, _, x2, y2 = self.shape:bbox()
	self:drawHealthBar(x1, y2 + 9, x2 - x1)
end

function Turtle:collide(otherObject, push)
	-- turtle is a mostly passive and only collides with the earth
	if otherObject == game.earth then
		LivingObject.collide(self, otherObject, push)
	end
end

function Turtle:suffer(attacker)
	self:takeHit(attacker.damage)
	if not self.dead then attacker:suffer(self) end
end

function Turtle:findHit(start, path)
	local center = self.shape:center()
	local _, _, _, bottom = self.shape:bbox()
	return math.findEntry(turtleBody.outline, vector.new(start.x - center, bottom - start.y), vector.new(path.x, -path.y))
end

function Turtle:die()
	if level.endless then return self:revive() end

	LivingObject.die(self)
	game:finish('lost')
end

function Turtle:destroy()
	if game.cat then game.cat:destroy() end
	LivingObject.destroy(self)
	game.turtle = nil
end