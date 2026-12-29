-- dust, sparks and what's left of dead enemies. it's only there to look at, nothing in the game depends on it
effects = {}

-- life: seconds. speed: pixels per second. size: at the start and at the end, 1 is 8 pixels
-- pull: how strong it falls. drag: how soon it slows down
local KINDS =
{
	dust = { life = { 0.25, 0.5 }, speed = { 30, 130 }, size = { 1.2, 0.4 }, pull = -60, drag = 5, color = { 0.80, 0.74, 0.62 } },
	sparks = { life = { 0.10, 0.25 }, speed = { 120, 340 }, size = { 0.6, 0.2 }, pull = 500, drag = 2, color = { 1, 0.93, 0.55 } },
	-- in the color of whoever they come from
	bits = { life = { 0.30, 0.55 }, speed = { 80, 280 }, size = { 0.9, 0.5 }, pull = 1000, drag = 1 }
}
local MOST = 400

function effects:load()
	local dot = love.image.newImageData(8, 8)
	dot:mapPixel(function(x, y) return 1, 1, 1, vector.new(x - 3.5, y - 3.5):len() < 4 and 1 or 0 end)
	self.dot = love.graphics.newImage(dot)
	self:clear()
end

function effects:clear()
	-- one particle system for every kind and color, because a color belongs to all of its particles
	self.systems = {}
end

function effects:system(kind, color)
	if not self.systems[color] then
		local system = love.graphics.newParticleSystem(self.dot, MOST)
		system:setParticleLifetime(unpack(kind.life))
		system:setSpeed(unpack(kind.speed))
		system:setSizes(unpack(kind.size))
		system:setLinearAcceleration(0, kind.pull)
		system:setLinearDamping(kind.drag)
		system:setColors(color[1], color[2], color[3], 1, color[1], color[2], color[3], 0)
		self.systems[color] = system
	end
	return self.systems[color]
end

-- throws some out of x, y. direction and spread: angles, everywhere without them
function effects:burst(name, x, y, count, direction, spread, color)
	local kind = KINDS[name]
	local system = self:system(kind, color or kind.color)
	system:setPosition(x, y)
	system:setDirection(direction or 0)
	system:setSpread(spread or 2 * math.pi)
	system:emit(count)
end

-- to both sides, along the ground
function effects:dust(x, ground, count)
	self:burst('dust', x - 10, ground - 3, count, math.pi + 0.25, 0.5)
	self:burst('dust', x + 10, ground - 3, count, -0.25, 0.5)
end

function effects:sparks(x, y, count, direction)
	self:burst('sparks', x, y, count, direction, direction and 1.4)
end

-- mostly up
function effects:bits(x, y, count, color)
	self:burst('bits', x, y, count, -math.pi / 2, 2.4, color)
end

function effects:update(dt)
	for _, system in pairs(self.systems) do system:update(dt) end
end

-- drawn through the camera, in level coordinates
function effects:draw()
	love.graphics.setColor(1, 1, 1)
	for _, system in pairs(self.systems) do love.graphics.draw(system) end
end

-- goes out from x to both sides, along the ground. age: from 0 to 1
function effects:drawWave(x, range, age)
	local reach, ground = range * math.sqrt(age), game:groundLevel()
	love.graphics.setColor(1, 1, 1, 1 - age)
	for _, side in ipairs({ -1, 1 }) do
		love.graphics.circle('fill', x + side * reach, ground - 6, 9 - 4 * age)
		love.graphics.circle('fill', x + side * reach * 0.75, ground - 4, 6 - 3 * age)
	end
	love.graphics.setLineWidth(3)
	love.graphics.line(x - reach, ground - 2, x + reach, ground - 2)
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end

effects:clear()
