-- only what an explosion looks like. whoever explodes decides who gets hurt
EXPLOSION_TIME = 0.4

Explosion = class('Explosion', GameObject)
Explosion.sequence = 0

function Explosion:initialize(x, y, radius)
	Explosion.sequence = Explosion.sequence + 1
	GameObject.initialize(self, 'Explosion#' .. Explosion.sequence, game.collider:addPoint(x, y))
	game.collider:setGhost(self.shape)
	self.layer = 3
	self.radius = radius
	self.age = 0
end

function Explosion:update(dt)
	self.age = self.age + dt
	if self.age > EXPLOSION_TIME then self:destroy() end
end

function Explosion:draw()
	local x, y = self.shape:center()
	local done = self.age / EXPLOSION_TIME
	local size = self.radius * math.sqrt(done)

	love.graphics.setColor(0.95, 0.40, 0.10, 0.9 * (1 - done))
	love.graphics.circle('fill', x, y, size)
	love.graphics.setColor(1, 0.90, 0.45, 1 - done)
	love.graphics.circle('fill', x, y, size * 0.6)
	love.graphics.setLineWidth(3)
	love.graphics.setColor(1, 1, 1, 1 - done)
	love.graphics.circle('line', x, y, size)
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end
