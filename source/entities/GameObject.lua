GameObject = class("GameObject")

function GameObject:initialize(name, shape)
	self.name = name
	-- add self to the game
	game.objects[name] = self
	-- set self's physical shape
	self.shape = shape
	shape.object = self
	-- every game object has an array of
	-- forces working on him and current speed
	self.forces = {}
	self.speed = vector.new()
	self.maxSpeed = MAX_SPEED
	self.team = TEAMS.NEUTRAL
	-- higher ones are drawn in front of lower ones: earth, turtle, everybody else, explosions
	self.layer = 2
end

function GameObject:update(dt)
end

function GameObject:draw()
	self.shape:draw("line")
end

function GameObject:drawHealth()
end

function GameObject:isHostileTo(otherObject)
	return otherObject.team ~= TEAMS.NEUTRAL and self.team ~= otherObject.team
end

function GameObject:move(vector)
	local x, y = vector:unpack()
	self.shape:move(x, y)
end

function GameObject:moveTo(x, y)
	local cx, cy = self.shape:center()
	self:move(vector.new(x - cx, y - cy))
end

-- for objects the collider keeps apart
function GameObject:touches(otherObject)
	local left, top, right, bottom = self.shape:bbox()
	local otherLeft, otherTop, otherRight, otherBottom = otherObject.shape:bbox()
	return left < otherRight and right > otherLeft and top < otherBottom and bottom > otherTop
end

-- from a point to the nearest part of self
function GameObject:distanceTo(x, y)
	local left, top, right, bottom = self.shape:bbox()
	return vector.new(x, y):dist(vector.new(math.clamp(x, left, right), math.clamp(y, top, bottom)))
end

function GameObject:collide(otherObject)
	local selfLeft, selfTop, selfRight, selfBottom = self.shape:bbox()
	local otherLeft, otherTop, otherRight, otherBottom = otherObject.shape:bbox()

	local angle = math.angleBetweenObjects(otherObject, self)
	local center = vector.new(otherObject.shape:center())
	local topRight = math.angle(center, vector.new(otherRight, otherTop))
	local topLeft = math.angle(center, vector.new(otherLeft, otherTop))
	local bottmRight = math.angle(center, vector.new(otherRight, otherBottom))
	local bottomLeft = math.angle(center, vector.new(otherLeft, otherBottom))

	local result
	-- how much of the speed is left after the collision
	local bounce = vector.new(SURFACE_FRICTION, -RESTITUTION)

	-- todo: handel Points better
	if instanceOf(Projectile, otherObject) then
		return "DOWN"
	end


	if angle > topRight or angle < topLeft then
		result="UP"
		local overlap = math.floor(selfBottom - otherTop)
		-- if the overlap is big enough (moving cat when the overlap is too small will cause stuttering)
		if overlap > 1 then
			-- move cat back
			local centerX, centerY = self.shape:center()
			self:moveTo(centerX, centerY - overlap)
		end

		self.forces[otherObject.name] = FORCES.EARTH
	elseif angle < topRight and angle > bottmRight then
		result="RIGHT"
		-- hitting a side doesn't stop a jump or a fall
		bounce = vector.new(-RESTITUTION, 1)
		self.forces[otherObject.name] = FORCES.MOVE_RIGHT + vector.new(20000,0)
	elseif angle > topLeft and angle < bottomLeft then
		result="LEFT"
		bounce = vector.new(-RESTITUTION, 1)
		self.forces[otherObject.name] = FORCES.MOVE_LEFT + vector.new(-20000,0)
	else
		result="DOWN"
	end

	-- apply collision affect on speed
	self.speed = self.speed:permul(bounce)

	return result
end

function GameObject:rebound(otherObject)
end

function GameObject:destroy()
	-- remove self from the world (the collider) and from the game
	game.collider:remove(self.shape)
	game.objects[self.name] = nil
end

function GameObject:__tostring()
	return self.name
end


-- a lot more than the screen, for whoever walks in or out of it
EARTH_WIDTH = 6000

Earth = class('Earth', GameObject)

function Earth:initialize(shape)
	GameObject.initialize(self, 'Earth', shape or
		game.collider:addRectangle(-EARTH_WIDTH / 2, game:groundLevel(), EARTH_WIDTH, 100))
	game.collider:setPassive(self.shape)
	self.layer = 0
end

-- stays below the turtle, so it never ends
function Earth:update()
	local _, y = self.shape:center()
	self:moveTo(game.turtle.shape:center(), y)
end

function Earth:draw()
	local ground = game:groundLevel()
	local left, width = camera._x, game:screenWidth()

	love.graphics.setColor(0.27, 0.20, 0.15)
	love.graphics.rectangle('fill', left, ground, width, 20)
	love.graphics.setColor(0.36, 0.52, 0.20)
	love.graphics.rectangle('fill', left, ground, width, 5)

	-- tufts of grass, so that it's clear when the camera moves
	for x = left - left % 60, left + width, 60 do
		love.graphics.polygon('fill', x, ground, x + 4, ground - 7, x + 8, ground)
	end

	love.graphics.setColor(1, 1, 1)
end
