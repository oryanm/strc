-- the boss: it blocks the turtle, leaps at whoever it can reach and calls rats.
-- its fur stops most of every hit, but it's dizzy after a leap that only hits the ground
RatKing = class('RatKing', Enemy)
ENEMIES.king.class = RatKing

-- how close to the turtle it starts to leap
KING_SIGHT = 560
-- how long it walks between two moves. it gets twice as fast until it's dead
KING_PAUSE = 1.8
-- how much of a hit gets through its fur
KING_FUR = 0.3

KING_LEAP_HEIGHT = 190
-- how far from its middle the landing throws a cat that stands on the ground
KING_WAVE_RANGE = 150
-- what the turtle loses when it lands on the shell
KING_CRASH_DAMAGE = 60
-- it only calls more rats when there are fewer than this
KING_ENOUGH_RATS = 8

-- time: how long it lasts, before the next one. force: how hard it pushes forward
-- damage and knockback: what happens to whoever touches it
KING_STATES =
{
	walk = { force = 800, damage = 15 },
	crouch = { time = 0.7, next = 'leap', force = 0, damage = 0 },
	leap = { time = 0.6, force = 0, damage = 25 },
	call = { time = 0.9, next = 'walk', force = 0, damage = 0 },
	-- pleased with itself after hitting the cat
	proud = { time = 0.8, next = 'walk', force = 0, damage = 0 },
	dizzy = { time = 2.4, next = 'walk', force = 0, damage = 0, knockback = 0 }
}

function RatKing:initialize(kind, x)
	Enemy.initialize(self, kind, x)
	self.moves = 0
	self:enter('walk')
end

function RatKing:enter(state)
	self.state = state
	self.stateTime = KING_STATES[state].time or KING_PAUSE * (0.5 + 0.5 * self.health / self.maxHealth)
	self.damage = KING_STATES[state].damage
	self.knockback = KING_STATES[state].knockback
	-- whatever it does next doesn't have to wait for its last bite
	self.nextBite = 0

	if state == 'walk' then
		self.direction = DIRECTION.LEFT
	elseif state == 'crouch' then
		self.direction = self:target() < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT
	elseif state == 'leap' then
		self:startLeap()
	end
	self.forces[WALK] = vector.new(self.direction * KING_STATES[state].force, 0)
end

function RatKing:update(dt)
	if self.state ~= 'walk' or self:seesTurtle() then self.stateTime = self.stateTime - dt end

	-- nothing pushes it off course
	if self.state == 'leap' then return self:fly() end

	if self.stateTime <= 0 then
		if self.state == 'call' then Enemy.spawn('rat') end
		self:enter(self.state == 'walk' and self:chooseMove() or KING_STATES[self.state].next)
	end

	-- it holds still when it's dizzy, but the cat can't reach it from its back
	if self.state == 'dizzy' then
		self.knockback = self:carriesCat() and 0.6 or 0
	end

	Enemy.update(self, dt)
end

function RatKing:seesTurtle()
	return self.shape:center() - game.turtle.shape:center() < KING_SIGHT
end

function RatKing:chooseMove()
	self.moves = self.moves + 1
	local rats = 0
	for _, enemy in ipairs(Enemy.all()) do
		if enemy.kind == ENEMIES.rat then rats = rats + 1 end
	end
	return self.moves % 3 == 0 and rats < KING_ENOUGH_RATS and 'call' or 'crouch'
end

-- where it wants to land, and whether that's on the turtle. behind the turtle it can't get the cat
function RatKing:target()
	local turtleX, catX = game.turtle.shape:center(), game.cat.shape:center()
	local shell = turtleX + turtleBody.halfWidth + self.kind.width / 2 + 2
	if game.cat.locked or catX < turtleX then return shell, true end

	local edge = camera._x + game:screenWidth() - self.kind.width / 2
	return math.clamp(catX, shell, edge), false
end

function RatKing:startLeap()
	local x, y = self.shape:center()
	self.leapX, self.leapY = x, y
	self.landingX, self.crashes = self:target()
	-- whether this leap has already hit the cat
	self.struck = false
	speakers:jumpSound()
end

function RatKing:fly()
	local done = math.clamp(1 - self.stateTime / KING_STATES.leap.time, 0, 1)
	self:moveTo(self.leapX + (self.landingX - self.leapX) * done,
		self.leapY - KING_LEAP_HEIGHT * 4 * done * (1 - done))
	if done == 1 then self:land() end
end

function RatKing:land()
	local x = self.shape:center()
	self.speed = vector.new()
	self.landTime, self.landX = game.time, x
	speakers:explosionSound()
	game:shake(KING_SHAKE)
	effects:dust(x - 40, game:groundLevel(), 12)
	effects:dust(x + 40, game:groundLevel(), 12)

	local cat = game.cat
	if self:isInWave(cat) then self:hurtCat() end
	-- the cat might have just died
	if not game:isRunning() then return end

	if self.crashes then
		self:enter('walk')
		game.turtle:takeHit(KING_CRASH_DAMAGE)
	else
		self:enter(self.struck and 'proud' or 'dizzy')
	end
end

-- a jump gets the cat over it
function RatKing:isInWave(cat)
	local _, _, _, feet = cat.shape:bbox()
	return not cat.locked and game:groundLevel() - feet < 10
		and math.abs(cat.shape:center() - self.shape:center()) < KING_WAVE_RANGE
end

-- once per leap
function RatKing:hurtCat()
	if self.struck then return end

	local cat, before = game.cat, game.cat.health
	cat:takeHit(self.damage)
	if cat.dead or cat.health == before then return end

	self.struck = true
	cat:throw(cat.shape:center() < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT)
end

function RatKing:collide(otherObject, push)
	if self.state ~= 'leap' then Enemy.collide(self, otherObject, push) end
end

function RatKing:strike(otherObject)
	if self.state ~= 'leap' then
		Enemy.strike(self, otherObject)
	-- on its way up the cat can still run away below it
	elseif otherObject == game.cat and not game.cat.locked and self.stateTime < KING_STATES.leap.time / 2 then
		self:hurtCat()
	end
end

-- the cat is too light to push it, except with its weapons
function RatKing:bump(attacker)
	if attacker ~= game.cat and self.state ~= 'leap' then Enemy.bump(self, attacker) end
end

function RatKing:takeHit(damage, attackKind)
	if self.state ~= 'dizzy' then damage = damage * KING_FUR end
	-- bullets come so fast that it would flicker
	if attackKind then self.flashTime = game.time end
	Enemy.takeHit(self, damage)
end

function RatKing:isFlashing()
	return self.flashTime ~= nil and game.time - self.flashTime < FLASH_TIME
end

function RatKing:die()
	local x, y = self.shape:center()
	Enemy.die(self)
	game:freeze(BOSS_DEATH_FREEZE)
	game:shake(KING_SHAKE)
	Explosion:new(x, y, self.kind.width)
	effects:sparks(x, y, 40)
end

function RatKing.isHere()
	for _, enemy in ipairs(Enemy.all()) do
		if instanceOf(RatKing, enemy) then return true end
	end
	return false
end

local DARK, GOLD, SHADE = { 0.25, 0.20, 0.12 }, { 1, 0.80, 0.15 }, { 0.82, 0.58, 0.10 }
local RED, DARK_RED, PINK = { 0.72, 0.13, 0.18 }, { 0.38, 0.06, 0.12 }, { 0.90, 0.55, 0.60 }
local WHITE, BLACK = { 0.96, 0.94, 0.88 }, { 0.1, 0.1, 0.1 }

local function block(color, x, y, width, height, corner)
	love.graphics.setColor(color)
	love.graphics.rectangle('fill', x, y, width, height, corner or 0)
end

-- x: its middle, y: its bottom
function RatKing.drawCrown(x, y, width)
	local unit = width / 10
	-- a dark one behind it is the outline
	for _, layer in ipairs({ { DARK, unit * 0.6 }, { GOLD, 0 } }) do
		local color, edge = unpack(layer)
		block(color, x - 5 * unit - edge, y - 3 * unit - edge, 10 * unit + 2 * edge, 3 * unit + 2 * edge)
		for i = -1, 1 do
			-- the one in the middle is the tallest
			local height = i == 0 and 6.5 * unit or 5.5 * unit
			block(color, x + i * 3.9 * unit - 1.1 * unit - edge, y - height - edge, 2.2 * unit + 2 * edge, height)
		end
	end
	block(SHADE, x - 5 * unit, y - 0.9 * unit, 10 * unit, 0.9 * unit)
	for i = -1, 1 do block(i == 0 and RED or WHITE, x + i * 3.2 * unit - 0.7 * unit, y - 2.6 * unit, 1.4 * unit, 1.4 * unit) end
end

-- how it holds itself in each state
-- drop: how far its body sinks between its feet. lean: how far it's turned, less is forward. step: how far a foot is ahead
-- flare: how far the cape flies up, from 0 to 1. arm: how far the scepter is turned. jaw: how far its mouth is open. slip: the crown
local POSES =
{
	walk = function(king)
		local step = math.sin(game.time * 9)
		return { drop = 2 * math.abs(step), step = 6 * step, flare = 0.08 + 0.05 * step, arm = -0.75 + 0.05 * step }
	end,
	-- it points at whoever is next
	crouch = function(king)
		return { drop = 16, lean = -0.05, step = 5, arm = -1.35, side = 1.5 * math.sin(king.stateTime * 90) }
	end,
	leap = function(king)
		-- it looks up on its way up, and down on its way down
		local rising = 2 * king.stateTime / KING_STATES.leap.time - 1
		return { drop = 4, lean = 0.10 * rising, step = -8, flare = 0.6 - 0.4 * rising, arm = -0.9 - 0.3 * rising, jaw = 6 }
	end,
	call = function(king)
		return { drop = -3, lean = 0.07, flare = 0.15, arm = -0.75 + 0.15 * math.sin(king.stateTime * 30), jaw = 9 + 2 * math.sin(king.stateTime * 45) }
	end,
	-- it laughs
	proud = function(king)
		return { drop = 4 * math.abs(math.sin(king.stateTime * 14)), lean = 0.04, arm = -0.8 + 0.1 * math.sin(king.stateTime * 28), jaw = 6 }
	end,
	dizzy = function(king)
		local sway = math.sin(game.time * 5)
		return { drop = 7, lean = 0.05 * sway, step = 4, arm = -1.85, jaw = 4, slip = -0.35 + 0.08 * sway }
	end
}

function RatKing:draw()
	local x = self.shape:center()
	local _, top, _, bottom = self.shape:bbox()
	local pose = setmetatable(POSES[self.state](self), { __index = function() return 0 end })

	love.graphics.push()
	love.graphics.translate(x + pose.side, bottom)
	-- it's drawn facing left
	love.graphics.scale(-self.direction, 1)
	self:drawBody(pose)
	love.graphics.pop()

	if self.state == 'crouch' then
		self:drawWarning(x, top - 32)
	elseif self.state == 'dizzy' then
		self:drawStars(x + 30 * self.direction, top - 40)
	end

	local age = self.landTime and (game.time - self.landTime) / 0.3 or 1
	-- it stays where the king landed, also between two steps
	if age < 1 then effects:drawWave(self.landX - self:drawOffset(), KING_WAVE_RANGE, age) end
	love.graphics.setColor(1, 1, 1)
end

-- above the crown
function RatKing:drawHealth()
	local left, top, right = self.shape:bbox()
	self:drawHealthBar(left, top - 26, right - left)
end

function RatKing:fur(shade)
	local red, green, blue = unpack(self.kind.color)
	return { red * shade, green * shade, blue * shade }
end

-- the middle of its feet is at 0, 0
function RatKing:drawBody(pose)
	-- the feet stay on the ground, everything else moves with the body
	self:drawFoot(24 - pose.step, 0.55)

	love.graphics.push()
	love.graphics.translate(0, pose.drop)
	love.graphics.rotate(pose.lean)
	-- it bends its knees, so its back sinks, but not its belly and its tail
	local sunk = math.max(pose.drop, 0)
	self:drawTail(30 * pose.flare, sunk)
	block(self:fur(1), -46, -82, 100, 74 - sunk, 8)
	block(self:fur(1.3), -42, -40, 46, 30 - sunk, 6)
	self:drawCape(pose)
	love.graphics.pop()

	self:drawFoot(-32 + pose.step, 0.7)

	love.graphics.push()
	love.graphics.translate(0, pose.drop)
	love.graphics.rotate(pose.lean)
	self:drawHead(pose)
	self:drawScepter(pose)
	love.graphics.pop()
end

function RatKing:drawFoot(x, shade)
	block(self:fur(shade), x - 13, -13, 30, 13, 4)
	for i = 0, 2 do block(PINK, x - 17 + i * 6, -5, 5, 5, 1) end
end

-- like the tail of a rat, but thicker
function RatKing:drawTail(lift, sunk)
	local y = -16 - sunk
	love.graphics.setColor(PINK)
	love.graphics.setLineWidth(8)
	love.graphics.line(48, y, 72, y + 2 - lift / 2)
	love.graphics.setLineWidth(6)
	love.graphics.line(70, y + 2 - lift / 2, 86, y - 6 - lift)
	love.graphics.setLineWidth(4)
	love.graphics.line(84, y - 5 - lift, 100, y - 2 - lift)
	love.graphics.setLineWidth(1)
end

-- a few stripes of cloth next to each other. when the king is half dead they're torn, and the white seam is gone
function RatKing:drawCape(pose)
	local torn = self.health < self.maxHealth / 2
	local count, ragged = 4, { 0.72, 0.95, 0.60, 0.84 }

	local function corner(across, down)
		return 2 + 54 * across + (6 + 26 * pose.flare) * across * down, -84 + (74 - math.max(pose.drop, 0) - 34 * pose.flare * across) * down
	end
	local function piece(color, from, to, top, bottom, edge)
		local x1, y1 = corner(from, top)
		local x2, y2 = corner(to, top)
		local x3, y3 = corner(to, bottom)
		local x4, y4 = corner(from, bottom)
		love.graphics.setColor(color)
		love.graphics.polygon('fill', x1 - edge, y1 - edge, x2 + edge, y2 - edge, x3 + edge, y3 + edge, x4 - edge, y4 + edge)
	end

	local function length(i) return torn and ragged[i] or 1 end
	for i = 1, count do piece(DARK_RED, (i - 1) / count, i / count, 0, length(i), 2) end
	for i = 1, count do
		piece(RED, (i - 1) / count, i / count, 0, length(i), 0)
		-- a fold
		piece(DARK_RED, (i - 0.12) / count, i / count, 0.2, length(i), 0)
	end
	if torn then return end

	piece(WHITE, 0, 1, 0.86, 1, 1)
	for i = 1, count do piece(BLACK, (i - 0.6) / count, (i - 0.42) / count, 0.90, 0.96, 0) end
end

function RatKing:drawHead(pose)
	local fur, angry = self:fur(1.12), self.state == 'crouch' or self.state == 'leap'

	-- the collar of the cape
	block(DARK, -20, -88, 27, 52, 6)
	block(WHITE, -18, -86, 23, 48, 5)
	for i = 0, 2 do block(BLACK, -4 + i % 2 * 4, -78 + i * 13, 3, 6, 1) end

	-- the mouth is behind the snout, so it opens below it
	block(self:fur(0.85), -62, -48 + pose.jaw, 34, 12, 4)
	if pose.jaw > 0 then block(DARK_RED, -60, -48, 28, pose.jaw + 2) end
	block(fur, -58, -90, 48, 48, 7)
	block(fur, -72, -64, 34, 19, 5)
	block(WHITE, -68, -46, 6, 10, 1)
	block(WHITE, -61, -46, 6, 10, 1)
	block(PINK, -77, -66, 10, 9, 3)

	love.graphics.setColor(self:fur(0.55))
	love.graphics.setLineWidth(2)
	love.graphics.line(-58, -56, -44, -59)
	love.graphics.line(-58, -52, -44, -51)
	love.graphics.setLineWidth(1)

	block(self:fur(0.85), -24, -92, 20, 22, 6)
	block(PINK, -20, -88, 12, 14, 4)

	self:drawEye(angry)

	love.graphics.push()
	love.graphics.translate(-39, -88)
	love.graphics.rotate(pose.slip)
	RatKing.drawCrown(0, 0, 32)
	love.graphics.pop()
end

function RatKing:drawEye(angry)
	if self.state == 'dizzy' then
		love.graphics.setColor(BLACK)
		love.graphics.setLineWidth(3)
		love.graphics.line(-52, -78, -43, -69)
		love.graphics.line(-52, -69, -43, -78)
		love.graphics.setLineWidth(1)
		return
	end

	block(angry and { 1, 0.15, 0.10 } or BLACK, -51, -78, 7, 9, 1)
	-- a heavy brow, which comes down when it's after somebody
	love.graphics.setColor(self:fur(0.55))
	local low = angry and 5 or 0
	love.graphics.polygon('fill', -56, -80 + low, -40, -84, -40, -80, -56, -76 + low)
end

-- a piece of cheese on a stick. it turns around the paw that holds it
function RatKing:drawScepter(pose)
	love.graphics.push()
	love.graphics.translate(-34, -28)
	love.graphics.rotate(pose.arm)

	block(DARK, -4, -52, 8, 70, 2)
	block({ 0.55, 0.38, 0.22 }, -2, -50, 4, 66, 1)
	love.graphics.setColor(DARK)
	love.graphics.polygon('fill', -20, -48, 17, -74, 17, -48)
	love.graphics.setColor(GOLD)
	love.graphics.polygon('fill', -13, -51, 14, -69, 14, -51)
	block(SHADE, -13, -54, 27, 4)
	block(SHADE, 5, -62, 5, 5, 1)
	block(SHADE, -3, -59, 4, 4, 1)
	love.graphics.pop()

	-- the arm goes over it
	block(self:fur(0.85), -36, -36, 30, 14, 5)
	block(PINK, -41, -35, 11, 12, 3)
end
