-- what dead enemies leave behind. only the cat can pick it up, and only for a few seconds
DROPS =
{
	heart = { color = { 0.90, 0.20, 0.25 }, pickUp = function() game.turtle:heal(80) end },
	power = { color = { 1, 0.80, 0.15 }, pickUp = function() game.cat:powerUp(8) end }
}

DROP_TIME = 6
DROP_SIZE = 24

Drop = class('Drop', GameObject)
Drop.sequence = 0

function Drop:initialize(kind, x, y)
	Drop.sequence = Drop.sequence + 1
	self.kind = kind
	GameObject.initialize(self, 'Drop#' .. Drop.sequence,
		game.collider:addRectangle(x - DROP_SIZE / 2, y - DROP_SIZE / 2, DROP_SIZE, DROP_SIZE))
	-- it goes through everything
	game.collider:setGhost(self.shape)
	self.age = 0
	-- pops out of the enemy
	self.speed = vector.new(0, -260)
end

function Drop:update(dt)
	self.age = self.age + dt
	if self.age > DROP_TIME then
		self:destroy()
		return
	end

	self.speed.y = self.speed.y + 900 * dt
	local x, y = self.shape:center()
	self:moveTo(x, math.min(y + self.speed.y * dt, game:groundLevel() - DROP_SIZE / 2))

	if self:touches(game.cat) then
		DROPS[self.kind].pickUp()
		self:destroy()
	end
end

function Drop:touches(object)
	local left, top, right, bottom = self.shape:bbox()
	local otherLeft, otherTop, otherRight, otherBottom = object.shape:bbox()
	return left < otherRight and right > otherLeft and top < otherBottom and bottom > otherTop
end

function Drop:draw()
	-- blink before it's gone
	if self.age > DROP_TIME - 2 and self.age * 8 % 1 < 0.4 then return end

	local x, y = self.shape:center()
	y = y - 2 + 2 * math.sin(self.age * 6)

	love.graphics.setColor(1, 1, 1)
	love.graphics.circle('fill', x, y, DROP_SIZE / 2)
	love.graphics.setColor(DROPS[self.kind].color)
	if self.kind == 'heart' then
		love.graphics.rectangle('fill', x - 3, y - 8, 6, 16)
		love.graphics.rectangle('fill', x - 8, y - 3, 16, 6)
	else
		love.graphics.polygon('fill', x + 3, y - 9, x - 6, y + 2, x - 1, y + 2)
		love.graphics.polygon('fill', x - 3, y + 9, x + 6, y - 2, x + 1, y - 2)
	end
	love.graphics.setColor(1, 1, 1)
end
