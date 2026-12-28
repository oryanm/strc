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