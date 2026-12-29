-- slow and heavy. it breaks shields and tears plates off, no matter which side it comes from
Hammer = class('Hammer', MeleeWeapon)
MELEE_WEAPONS.hammer = Hammer
Hammer.label = 'Warhammer'
Hammer.news = "You found a warhammer! It's slow, but it breaks shields and plates from the front."

-- how far it's turned: 0 is straight up, more is towards the front. it rests on the shoulder
local RESTING, RAISED, DOWN = -0.9, -1.9, 1.75
-- how much of the windup it comes down for, and how long it stays down
local FALL_TIME, DOWN_TIME = 0.08, 0.2

function Hammer:initialize(owner)
	MeleeWeapon.initialize(self, owner, game.collider:addRectangle(0, 0, 70, 67))
	self.baseDamage = 100
	self.attackKind = 'hammer'
	-- even somebody steady feels it
	self.knockback = 1.5
	self.hitTime = 0.1
	self.swingTime = HAMMER_TIME

	self.reach = 45
	self:followOwner()
end

-- it only hits once it's down
function Hammer:swing()
	self.swingStart = game.time
	self.swingHandle = game.timer.add(HAMMER_WINDUP, function()
		self.swingHandle = nil
		self:hit()

		local x = self.shape:center()
		local _, _, _, bottom = self.shape:bbox()
		if game:groundLevel() - bottom < 10 then effects:dust(x, game:groundLevel(), 4) end
	end)
end

function Hammer:swingSound()
	speakers:playSoundEffect('mel.wav', nil, 1, 0.6)
end

function Hammer:impact()
	game:freeze(HAMMER_FREEZE)
	game:shake(HAMMER_SHAKE)
end

-- a swing that isn't down yet never happened
function Hammer:safe()
	if not self.swingHandle then return end

	game.timer.cancel(self.swingHandle)
	game.timer.cancel(self.readyHandle)
	self.swingHandle, self.swingStart = nil, nil
	self.ready = true
end

function Hammer:angle()
	local time = self.swingStart and game.time - self.swingStart or HAMMER_TIME
	local function turn(from, to, start, stop)
		return from + (to - from) * math.clamp((time - start) / (stop - start), 0, 1)
	end

	if time < HAMMER_WINDUP - FALL_TIME then return turn(RESTING, RAISED, 0, HAMMER_WINDUP - FALL_TIME) end
	if time < HAMMER_WINDUP then return turn(RAISED, DOWN, HAMMER_WINDUP - FALL_TIME, HAMMER_WINDUP) end
	return turn(DOWN, RESTING, HAMMER_WINDUP + DOWN_TIME, HAMMER_TIME)
end

function Hammer:draw()
	-- there's no room for it on the turtle
	if self.owner.weapon ~= self then return end

	local x, y = self.owner.shape:center()
	love.graphics.push()
	love.graphics.translate(x + 6 * self.owner.direction, y + 4)
	-- it's drawn facing right
	love.graphics.scale(self.owner.direction, 1)
	love.graphics.rotate(self:angle())

	love.graphics.setColor(0.45, 0.30, 0.18)
	love.graphics.rectangle('fill', -2, -50, 5, 58, 2)
	love.graphics.setColor(0.25, 0.28, 0.32)
	love.graphics.rectangle('fill', -17, -64, 34, 21, 4)
	love.graphics.setColor(0.58, 0.64, 0.70)
	love.graphics.rectangle('fill', -15, -62, 30, 17, 3)
	love.graphics.setColor(0.80, 0.65, 0.30)
	love.graphics.rectangle('fill', -4, -64, 8, 21)
	love.graphics.pop()

	love.graphics.setColor(1, 1, 1)
end
