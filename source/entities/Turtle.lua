Turtle = class('Turtle', LivingObject)

-- how close an enemy gets to the shell before the turtle hides its head
HEAD_SAFE_DISTANCE = 130

function Turtle:initialize(shape)
	local points = {}
	for _, point in ipairs(turtleBody.outline) do
		points[#points + 1] = 150 + point.x
		points[#points + 1] = 400 - point.y
	end
	LivingObject.initialize(self, 'Turtle', shape or game.collider:addPolygon(unpack(points)))
	self.direction = DIRECTION.RIGHT
	-- the turtle is a tank. it hardly scratches whoever bumps into it
	self:setHealth(1000)
	self.damage = 1
	self.team = TEAMS.GOODSIDE
	self.layer = 1
	-- how far the head is out of the shell, from 0 to 1
	self.headOut = 1
end

function Turtle:update(dt)
	LivingObject.update(self, dt)
	-- it's in at once, but takes its time to come out
	self.headOut = math.clamp(self.headOut + (self:isThreatened() and -8 or 1.5) * dt, 0, 1)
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
	local _, _, _, bottom = self.shape:bbox()
	turtleBody.draw(self.shape:center(), bottom, self.headOut, game.time)
end

function Turtle:heal(amount)
	self.health = math.min(self.health + amount, self.maxHealth)
end

-- is somebody too heavy to push standing right in front of the shell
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

-- how many clingers hold on to the shell
function Turtle:countClingers()
	local count = 0
	for _, object in pairs(game.objects) do
		if instanceOf(Clinger, object) and object.latched then count = count + 1 end
	end
	return count
end

function Turtle:calculatePositionDelta(dt, acceleration)
	local delta = LivingObject.calculatePositionDelta(self, dt, acceleration)
	delta.x = delta.x / (1 + CLINGER_WEIGHT * self:countClingers())
	if self:isBlocked() then
		self.speed.x = math.min(self.speed.x, 0)
		delta.x = math.min(delta.x, 0)
	end
	return delta
end

function Turtle:drawHealth()
	-- below the turtle. the cat is in the way above it
	local x1, _, x2, y2 = self.shape:bbox()
	self:drawHealthBar(x1, y2 + 9, x2 - x1)
end

function Turtle:collide(otherObject, push)
	-- turtle is a mostly passive and only collides with the earth
	if otherObject == game.earth then
		LivingObject.collide(self, otherObject, push)
	end
end

-- nothing moves the turtle. whoever bites it gets scratched and bounces off
function Turtle:suffer(attacker)
	self:takeHit(attacker.damage)
	if not self.dead then attacker:suffer(self) end
end

-- how far along the path a bullet hits the shell: 0 is the start, 1 is the end. nil if it doesn't
function Turtle:findHit(start, path)
	local center = self.shape:center()
	local _, _, _, bottom = self.shape:bbox()
	-- the same way up as the outline
	local x, y, pathX, pathY = start.x - center, bottom - start.y, path.x, -path.y
	local enter, leave = 0, 1

	-- the bullet is in the shell while it's on the inner side of every edge
	for i, from in ipairs(turtleBody.outline) do
		local to = turtleBody.outline[i % #turtleBody.outline + 1]
		local outX, outY = from.y - to.y, to.x - from.x
		-- how far out it starts, and how much further the path takes it
		local distance = (x - from.x) * outX + (y - from.y) * outY
		local change = pathX * outX + pathY * outY

		if change < 0 then
			enter = math.max(enter, -distance / change)
		elseif change > 0 then
			leave = math.min(leave, -distance / change)
		elseif distance > 0 then
			return nil
		end
	end

	if enter <= leave then return enter end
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