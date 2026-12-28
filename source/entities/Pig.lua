-- flies up to the turtle, stops for a moment, and dives at it with a bomb
Pig = class('Pig', Enemy)
ENEMIES.pig.class = Pig

-- how far from the turtle's center it stops to aim, and for how long
DIVE_DISTANCE = 340
DIVE_WARNING = 0.6
DIVE_SPEED = 420

-- the turtle gets the pig's whole damage. the cat only gets hurt on foot
BLAST_RADIUS = 60
BLAST_CAT_DAMAGE = 20

function Pig:initialize(kind, x, altitude)
	Enemy.initialize(self, kind, x, altitude)
	self.forces[GRAVITY] = nil
	self.maxSpeed = vector.new(self.kind.topSpeed, MAX_SPEED.y)
	-- 'fly', 'aim' or 'dive'
	self.state = 'fly'
end

function Pig:update(dt)
	if self.state == 'fly' then
		if math.abs(game.turtle.shape:center() - self.shape:center()) < DIVE_DISTANCE then self:aim() end
	elseif self.state == 'aim' then
		self.aimTime = self.aimTime - dt
		if self.aimTime <= 0 then self:dive() end
	end

	if self.state == 'dive' then
		-- nothing pushes it off course
		self.speed = self.course:clone()
	else
		self.forces[FLY] = self:calculateFlyingForce()
	end

	Enemy.update(self, dt)
end

function Pig:aim()
	self.state = 'aim'
	self.aimTime = DIVE_WARNING
	self.forces[WALK] = nil
	self.speed.x = 0
end

function Pig:dive()
	local position = vector.new(self.shape:center())
	local x, y = game.turtle.shape:center()

	self.state = 'dive'
	self.forces[FLY] = nil
	self.course = (vector.new(x + math.random(-60, 60), y) - position):normalized() * DIVE_SPEED
	self.maxSpeed = vector.new(DIVE_SPEED, DIVE_SPEED)
end

-- a spring which holds it at its altitude
function Pig:calculateFlyingForce()
	local _, y = self.shape:center()
	local cruise = game:groundLevel() - self.altitude - self.kind.height / 2

	return vector.new(0, (cruise - y) * 30 - self.speed.y * 8)
end

function Pig:collide(otherObject)
	if self.dead then return end

	if otherObject == game.turtle or otherObject == game.cat or otherObject == game.earth then
		self:explode()
	else
		Enemy.collide(self, otherObject)
	end
end

function Pig:explode()
	local x, y = self.shape:center()
	-- nobody killed it, so it doesn't count and leaves nothing behind
	self:destroy()
	Explosion:new(x, y, BLAST_RADIUS)
	speakers:explosionSound()

	if not game.cat.locked and game.cat:distanceTo(x, y) < BLAST_RADIUS then
		game.cat:takeHit(BLAST_CAT_DAMAGE)
	end
	-- the cat might have just died
	if game:isRunning() and game.turtle:distanceTo(x, y) < BLAST_RADIUS then
		game.turtle:takeHit(self.damage)
	end
end

function Pig:draw()
	local x, y = self.shape:center()
	local width, height = self.kind.width, self.kind.height
	local shake = self.state == 'aim' and 1.5 * math.sin(self.aimTime * 90) or 0

	love.graphics.push()
	love.graphics.translate(x + shake, y)
	-- it's drawn facing left
	if self.state == 'dive' then
		love.graphics.scale(self.course.x > 0 and -1 or 1, 1)
		love.graphics.rotate(-math.atan2(self.course.y, math.abs(self.course.x)))
	end

	-- the bomb, with a burning fuse
	love.graphics.setColor(0.13, 0.13, 0.15)
	love.graphics.circle('fill', 2, height / 2 + 3, 8)
	love.graphics.setColor(1, 0.75, 0.20)
	love.graphics.circle('fill', 11, height / 2 + 1, 2 + 1.5 * math.abs(math.sin(game.time * 25)))

	-- it blinks red while it aims
	if self.state == 'aim' and self.aimTime * 10 % 1 > 0.5 then
		love.graphics.setColor(1, 0.30, 0.25)
	else
		love.graphics.setColor(self.kind.color)
	end
	love.graphics.rectangle('fill', -width / 2, -height / 2, width, height, 4)
	love.graphics.rectangle('fill', -width / 2 - 5, -2, 8, 8, 2)

	-- a wing, which it folds for the dive
	love.graphics.setColor(1, 1, 1)
	local flap = self.state == 'dive' and -4 or 16 * math.sin(game.time * 18)
	love.graphics.polygon('fill', -2, -3, 10, -3, 12, -3 + flap)

	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.rectangle('fill', -width / 2 + 4, -height / 2 + 5, 3, 4)
	love.graphics.pop()

	if self.state == 'aim' then self:drawWarning(x, y - height / 2 - 14) end
	love.graphics.setColor(1, 1, 1)
end
