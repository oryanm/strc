-- runs to the turtle and holds on to the shell, where the gun can't reach it.
-- from there it drains the turtle and slows it down, until the cat claws it off
Clinger = class('Clinger', Enemy)
ENEMIES.clinger.class = Clinger

-- how much it drains and how often
DRAIN_DAMAGE = 4
DRAIN_TIME = 0.5
-- how much slower each one makes the turtle: two of them halve its speed
CLINGER_WEIGHT = 0.5

function Clinger:initialize(kind, x)
	Enemy.initialize(self, kind, x)
	self.latched = false
	-- they climb to different heights so they can be told apart, all of them in reach of the claws
	self.perch = game:groundLevel() - 12 - 19 * (Enemy.sequence % 3)
end

function Clinger:update(dt)
	if self.latched then
		self:cling(dt)
	else
		Enemy.update(self, dt)
	end
end

function Clinger:collide(otherObject, push)
	-- nothing moves it once it holds on
	if self.latched then return end

	if otherObject == game.turtle then
		self:latch()
	else
		Enemy.collide(self, otherObject, push)
	end
end

-- it's busy once it holds on, so it doesn't bite anybody
function Clinger:strike(otherObject)
	if not self.latched then Enemy.strike(self, otherObject) end
end

function Clinger:latch()
	self.latched = true
	self.side = self.shape:center() < game.turtle.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT
	self.drainTime = DRAIN_TIME
end

function Clinger:cling(dt)
	local _, y = self.shape:center()
	y = y + math.clamp(self.perch - y, -90 * dt, 90 * dt)
	local edge = turtleBody.widthAt(game:groundLevel() - y)
	self:moveTo(game.turtle.shape:center() + self.side * (edge + self.kind.width / 2 - 3), y)

	self.drainTime = self.drainTime - dt
	if self.drainTime <= 0 then
		self.drainTime = DRAIN_TIME
		game.turtle:takeHit(DRAIN_DAMAGE)
	end
end

-- a single hit of the claws kills it there
function Clinger:drawHealth()
	if not self.latched then Enemy.drawHealth(self) end
end

function Clinger:draw()
	local x, y = self.shape:center()
	local size = self.kind.width / 2
	-- it swells with every gulp
	if self.latched then size = size + 2 * (1 - self.drainTime / DRAIN_TIME) end

	-- legs
	love.graphics.setColor(0.10, 0.30, 0.28)
	love.graphics.setLineWidth(2)
	for i = -1, 1 do
		local step = self.latched and 0 or 3 * math.sin(game.time * 30 + i * 2)
		love.graphics.line(x + i * 5, y, x + i * 9 + step, y + size + 1)
		love.graphics.line(x + i * 5, y, x + i * 9 - step, y - size - 1)
	end
	love.graphics.setLineWidth(1)

	love.graphics.setColor(self.kind.color)
	love.graphics.circle('fill', x, y, size)
	love.graphics.setColor(1, 0.95, 0.80)
	love.graphics.circle('fill', x - 3, y - 3, 3)
	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.circle('fill', x - 4, y - 3, 1.5)
	love.graphics.setColor(1, 1, 1)
end
