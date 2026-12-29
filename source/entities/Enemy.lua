-- force: how hard it pushes forward. friction with earth turns it into a steady speed
-- topSpeed: for enemies without friction to slow them down
-- altitude: how high above earth it flies. every enemy picks its own between the lowest and the highest
-- pack: how many come at once
-- blocks: the turtle can't walk past it
-- steady: how much of a bump it feels, knockback: how much of a bump it gives
-- bite: seconds from one bite to the next while it touches somebody
-- drop: the chance that it leaves something behind
-- crush: small enough for a fast turtle to run over. how much of its pace that costs, out of 1
-- title: for a boss, shown when it comes in
-- class: for enemies that do more than walk or fly at the turtle
ENEMIES =
{
	grunt = { width = 20, height = 20, health = 50, damage = 10, bite = 0.55, force = 1000, drop = 0.1, crush = 0.3, color = { 0.80, 0.27, 0.22 } },
	runner = { width = 16, height = 26, health = 20, damage = 5, bite = 0.26, force = 2800, drop = 0.1, crush = 0.3, color = { 0.95, 0.62, 0.15 } },
	pig = { width = 32, height = 22, health = 30, damage = 100, force = 1000, topSpeed = 130, altitude = { 30, 400 }, drop = 0.1, color = { 0.96, 0.62, 0.70 } },
	rat = { width = 16, height = 10, health = 10, damage = 2, bite = 0.33, force = 2200, pack = 8, knockback = 0.3, drop = 0.03, crush = 0.25, color = { 0.86, 0.80, 0.90 } },
	tank = { width = 58, height = 52, health = 150, damage = 12, bite = 0.74, force = 800, armour = 3, blocks = true, steady = 0.2, drop = 1, color = { 0.50, 0.36, 0.26 } },
	shield = { width = 26, height = 44, health = 100, damage = 10, bite = 0.55, force = 900, steady = 0.1, drop = 0.3, color = { 0.45, 0.35, 0.62 } },
	clinger = { width = 18, height = 18, health = 40, damage = 3, bite = 0.5, force = 2400, drop = 0.1, color = { 0.25, 0.70, 0.62 } },
	king = { title = 'The Rat King', width = 120, height = 96, health = 1200, damage = 15, bite = 0.74, force = 800, blocks = true, steady = 0.05, drop = 0, color = { 0.50, 0.46, 0.56 } }
}

Enemy = class('Enemy', LivingObject)
Enemy.sequence = 0

function Enemy.all()
	local enemies = {}
	for _, object in pairs(game.objects) do
		if instanceOf(Enemy, object) then enemies[#enemies + 1] = object end
	end
	return enemies
end

-- how crowded it is. a pack counts as one enemy
function Enemy.crowd()
	local crowd = 0
	for _, enemy in ipairs(Enemy.all()) do crowd = crowd + 1 / (enemy.kind.pack or 1) end
	return crowd
end

-- x and altitude: only for the debug level. returns the last one of a pack
function Enemy.spawn(kind, x, altitude)
	x = x or camera._x + game:screenWidth() + 60
	local enemy
	for i = 1, ENEMIES[kind].pack or 1 do
		enemy = (ENEMIES[kind].class or Enemy):new(kind, x, altitude)
		x = x + ENEMIES[kind].width * (0.7 + math.random())
	end
	return enemy
end

function Enemy:initialize(kind, x, altitude)
	Enemy.sequence = Enemy.sequence + 1
	self.kind = ENEMIES[kind]
	self.altitude = self.kind.altitude and (altitude or math.random(unpack(self.kind.altitude))) or 0
	LivingObject.initialize(self, 'Enemy#' .. Enemy.sequence, game.collider:addRectangle(
		x or camera._x + game:screenWidth() + 60,
		game:groundLevel() - self.altitude - self.kind.height,
		self.kind.width, self.kind.height))
	game.collider:addToGroup('Enemies', self.shape)

	self:setHealth(self.kind.health)
	self.damage = self.kind.damage
	self.knockback = self.kind.knockback
	self.nextBite = 0
	self.team = TEAMS.DARKSIDE
	self.forces[WALK] = vector.new(self.direction * self.kind.force, 0)
end

function Enemy:update(dt)
	LivingObject.update(self, dt)

	-- it can't come back from here
	local _, top, right = self.shape:bbox()
	if right < camera._x - 100 or top > game:mapHeight() then
		self:destroy()
	end
end

function Enemy:collide(otherObject, push)
	-- the cat is too light to stop anybody
	if otherObject == game.earth or otherObject == game.turtle then
		LivingObject.collide(self, otherObject, push)
	end
end

-- one bite, and then it takes a moment until the next one
function Enemy:strike(otherObject)
	-- it can touch the claws too, but not bite them
	if not instanceOf(LivingObject, otherObject) or not self:isHostileTo(otherObject) then return end
	if otherObject == game.turtle and game.turtle:runOver(self) then return end
	if game.time < self.nextBite then return end

	self.nextBite = game.time + self.kind.bite
	otherObject:suffer(self)
end

function Enemy:bump(attacker)
	local before = self.speed
	LivingObject.bump(self, attacker)
	self.speed = before + (self.speed - before) * (self.kind.steady or 1)
end

-- how far along the path a bullet hits it: 0 is the start, 1 is the end. nil if it doesn't
function Enemy:findHit(start, path)
	local left, top, right, bottom = self.shape:bbox()
	return math.findEntry({ vector.new(left, bottom), vector.new(right, bottom), vector.new(right, top), vector.new(left, top) },
		start, path)
end

function Enemy:die()
	game.kills = game.kills + 1
	local x, y = self.shape:center()
	LivingObject.die(self)
	-- the bigger it was, the more there is left
	effects:bits(x, y, math.ceil(self.kind.width / 3), self.kind.color)

	if math.random() < self.kind.drop then
		Drop:new(math.random() < 0.65 and 'heart' or 'power', x, y)
	end
end

function Enemy:draw()
	local x1, y1, x2, y2 = self.shape:bbox()
	-- rats are drawn a bit bigger than they are, or they'd be hard to see
	if self.kind.pack then x1, y1, x2 = x1 - 2, y1 - 3, x2 + 2 end
	local width, height = x2 - x1, y2 - y1

	love.graphics.setColor(self.kind.color)
	love.graphics.rectangle('fill', x1, y1, width, height, 4)

	if self.kind.pack then
		-- an ear and a tail
		love.graphics.circle('fill', x1 + 9, y1, 4)
		love.graphics.setLineWidth(2)
		love.graphics.setColor(0.90, 0.55, 0.60)
		love.graphics.line(x2, y2 - 3, x2 + 6, y2 - 7, x2 + 12, y2 - 5)
		love.graphics.setLineWidth(1)
	end

	love.graphics.setColor(0.1, 0.1, 0.1)
	love.graphics.rectangle('fill', x1 + 4, y1 + 5, 3, 4)
	love.graphics.setColor(1, 1, 1)
end

-- does the cat stand on its back
function Enemy:carriesCat()
	local x1, _, x2, feet = game.cat.shape:bbox()
	local left, top, right = self.shape:bbox()
	return x2 > left and x1 < right and feet < top + 15
end

-- stars around the head of somebody dizzy
function Enemy:drawStars(x, y)
	love.graphics.setColor(1, 0.90, 0.30)
	for i = 0, 2 do
		local angle = game.time * 6 + i * 2 * math.pi / 3
		local starX, starY = x + 20 * math.cos(angle), y + 5 * math.sin(angle)
		love.graphics.polygon('fill', starX - 4, starY, starX, starY - 4, starX + 4, starY, starX, starY + 4)
	end
end

-- a big exclamation mark standing on x, y
function Enemy:drawWarning(x, y)
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.polygon('fill', x - 8, y - 36, x + 8, y - 36, x + 5, y - 10, x - 5, y - 10)
	love.graphics.circle('fill', x, y - 3, 6)
	love.graphics.setColor(1, 0.25, 0.15)
	love.graphics.polygon('fill', x - 6, y - 34, x + 6, y - 34, x + 3, y - 12, x - 3, y - 12)
	love.graphics.circle('fill', x, y - 3, 4)
end

-- whoever comes in a pack dies from a single hit
function Enemy:drawHealth()
	if not self.kind.pack then LivingObject.drawHealth(self) end
end
