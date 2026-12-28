Turtle = class('Turtle', LivingObject)

function Turtle:initialize(shape)
	LivingObject.initialize(self, 'Turtle', shape or
		game.collider:addRectangle(50, 300, 200, 100))
	self.direction = DIRECTION.RIGHT
	-- the turtle is a tank. it hardly scratches whoever bumps into it
	self:setHealth(1000)
	self.damage = 1
	self.team = TEAMS.GOODSIDE
	self.layer = 1
end

function Turtle:draw()
	local left, _, _, bottom = self.shape:bbox()
	turtleBody.draw(left, bottom, left, game.time)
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

function Turtle:collide(otherObject)
	-- turtle is a mostly passive and only collides with the earth
	if otherObject == game.earth then
		LivingObject.collide(self, otherObject)
	end
end

-- how far along the path a bullet hits the shell: 0 is the start, 1 is the end. nil if it doesn't
function Turtle:findHit(start, path)
	local left, top, right, bottom = self.shape:bbox()
	local x1, x2 = (left - start.x) / path.x, (right - start.x) / path.x
	local y1, y2 = (top - start.y) / path.y, (bottom - start.y) / path.y
	-- the bullet is inside the shell while it's both between its sides and between its top and bottom
	local enter = math.max(math.min(x1, x2), math.min(y1, y2), 0)
	local leave = math.min(math.max(x1, x2), math.max(y1, y2), 1)

	if enter <= leave then return enter end
end

function Turtle:rebound(otherObject)
	self.forces[otherObject.name] = nil

	if self:isHostileTo(otherObject) and not otherObject.dead then
		self:takeHit(otherObject.damage)
	end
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