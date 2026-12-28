Turtle = class('Turtle', LivingObject)

function Turtle:initialize(shape)
	LivingObject.initialize(self, 'Turtle', shape or
		game.collider:addRectangle(50, 300, 200, 100))
	self.direction = DIRECTION.RIGHT
	-- the turtle is a tank. it only scratches whoever bumps into it
	self:setHealth(1000)
	self.damage = 5
	self.team = TEAMS.GOODSIDE
end

function Turtle:draw()
	local x1,y1, x2,y2 = self.shape:bbox()
	love.graphics.draw(turtlei, math.floor(x1), math.floor(y1))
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
	LivingObject.die(self)
	game:finish('lost')
end

function Turtle:destroy()
	if game.cat then game.cat:destroy() end
	LivingObject.destroy(self)
	game.turtle = nil
end