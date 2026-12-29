MeleeWeapon = class("MeleeWeapon", Weapon)
-- the claws, and whatever else the cat finds. a level says which ones it has
MELEE_WEAPONS = { claws = MeleeWeapon }
MeleeWeapon.label = 'Claws'

function MeleeWeapon:initialize(owner, shape)
	Weapon.initialize(self, 'MeleeWeapon', owner, shape or
		-- as high as the cat, to reach a rat at its feet
		game.collider:addRectangle(0, 0, 50, 67))
	self.baseDamage = 50
	self.attackKind = 'claws'
	-- how long a swing hurts, and how long until the next one
	self.hitTime = 0.2
	self.swingTime = 0.4

	self.reach = 35
	self:followOwner()
	game.collider:setGhost(self.shape)
	self.ready = true
	-- whoever this swing has already hit
	self.struck = {}
end

function MeleeWeapon:attack()
	if not self.ready then return end

	self.ready = false
	self.readyHandle = game.timer.add(self.swingTime, function()
		self.ready = true
	end)
	self:swing()
end

function MeleeWeapon:swing()
	self:hit()
end

-- hurt whoever it touches from now on, for a moment
function MeleeWeapon:hit()
	self.struck = {}
	self.attacking = true
	self.damage = self.baseDamage * self.owner:strength()
	game.collider:setSolid(self.shape)

	game.timer.add(self.hitTime, function()
		-- make sure self is not dead.
		-- otherwise collider will throw exception
		if game.objects[self.name] then
			game.collider:setGhost(self.shape)
		end
		self.attacking = false
	end)

	self:swingSound()
end

function MeleeWeapon:swingSound()
	speakers:playSoundEffect('mel.wav')
end

-- the first hit of a swing
function MeleeWeapon:impact()
	game:freeze(CLAW_FREEZE)
	gamepad:rumble(0.3, 0.1)
end

function MeleeWeapon:strike(otherObject)
	if not self:isHostileTo(otherObject) or self.struck[otherObject] then return end
	-- once per swing. it might hit a whole pack one by one
	if not next(self.struck) then self:impact() end
	self.struck[otherObject] = true
	local x, y = otherObject.shape:center()
	effects:sparks(x, y, 7)
	otherObject:suffer(self)
end

function MeleeWeapon:draw()
	if not self.attacking then return end

	-- three claw marks
	local x1, y1, x2, y2 = self.shape:bbox()
	love.graphics.setLineWidth(3)
	for i = 0, 2 do
		local top, bottom = x1 + 20 + i * 14, x1 + 4 + i * 14
		if self.owner.direction == DIRECTION.LEFT then top, bottom = x1 + x2 - top, x1 + x2 - bottom end
		love.graphics.line(top, y1 + 6, (top + bottom) / 2 + 5 * self.owner.direction, (y1 + y2) / 2, bottom, y2 - 6)
	end
	love.graphics.setLineWidth(1)
end