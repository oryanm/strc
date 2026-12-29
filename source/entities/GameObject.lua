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
	self.layer = 2
	self.slide = 0
end

function GameObject:update(dt)
end

function GameObject:draw()
	self.shape:draw("line")
end

function GameObject:drawHealth()
end

function GameObject:isFlashing()
	return false
end

function GameObject:rememberPosition()
	local x, y = self.shape:bbox()
	self.previousX, self.previousY = x + self.slide, y
end

function GameObject:drawOffset()
	if not self.previousX then return 0, 0 end

	local x, y = self.shape:bbox()
	local missing = 1 - game.blend
	return math.floor(x + self.slide * game.blend + (self.previousX - x) * missing) - math.floor(x),
		math.floor(y + (self.previousY - y) * missing) - math.floor(y)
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

function GameObject:touches(otherObject)
	local left, top, right, bottom = self.shape:bbox()
	local otherLeft, otherTop, otherRight, otherBottom = otherObject.shape:bbox()
	return left < otherRight and right > otherLeft and top < otherBottom and bottom > otherTop
end

function GameObject:distanceTo(x, y)
	local left, top, right, bottom = self.shape:bbox()
	return vector.new(x, y):dist(vector.new(math.clamp(x, left, right), math.clamp(y, top, bottom)))
end

function GameObject:collide(otherObject, push)
end

function GameObject:strike(otherObject)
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


EARTH_WIDTH = 6000

Earth = class('Earth', GameObject)

function Earth:initialize(shape)
	GameObject.initialize(self, 'Earth', shape or
		game.collider:addRectangle(-EARTH_WIDTH / 2, game:groundLevel(), EARTH_WIDTH, 100))
	game.collider:setPassive(self.shape)
	self.layer = 0
end

function Earth:update()
	local _, y = self.shape:center()
	self:moveTo(game.turtle.shape:center(), y)
end

function Earth:draw()
	local ground = game:groundLevel()
	local left, width = camera.viewX, game:screenWidth()

	love.graphics.setColor(0.27, 0.20, 0.15)
	love.graphics.rectangle('fill', left, ground, width, 20 + MAX_SHAKE)
	love.graphics.setColor(0.36, 0.52, 0.20)
	love.graphics.rectangle('fill', left, ground, width, 5)

	for x = left - left % 60, left + width, 60 do
		love.graphics.polygon('fill', x, ground, x + 4, ground - 7, x + 8, ground)
	end

	love.graphics.setColor(1, 1, 1)
end
