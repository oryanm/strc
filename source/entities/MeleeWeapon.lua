MeleeWeapon = class("MeleeWeapon", Weapon)

function MeleeWeapon:initialize(owner, shape)
	Weapon.initialize(self, 'MeleeWeapon', owner, shape or
		game.collider:addRectangle(0, 0, 50, 50))
	self.damage = 50
	-- bullets the cat gets for a kill
	self.loot = 15

	self.reach = 35
	self:followOwner()
	game.collider:setGhost(self.shape)
	self.ready = true
end

function MeleeWeapon:attack()
	if self.ready then
		self.attacking = true
		self.ready = false
		game.collider:setSolid(self.shape)

		game.timer.add(0.2, function()
			-- make sure self is not dead.
			-- otherwise collider will throw exception
			if game.objects[self.name] then
				game.collider:setGhost(self.shape)
			end
			self.attacking = false
		end)

		game.timer.add(0.4, function()
			self.ready = true
		end)

		speakers:playSoundEffect('mel.wav')
	end
end

-- this is the only way to get more ammo, so the cat can't stay on the turtle forever
function MeleeWeapon:onKill(victim)
	self.owner.weapons.long:addAmmo(self.loot)
	self.lootTime = game.time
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