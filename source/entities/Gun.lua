Gun = class('Gun', Weapon)

function Gun:initialize(owner, shape)
	Weapon.initialize(self, 'Gun', owner, shape or
		game.collider:addRectangle(0, 0, 30, 10))

	self.reach = 20
	self:followOwner()
	game.collider:setGhost(self.shape)
	self.fireRate = 0.08
	self.clipSize = 30
	self.loadedAmmo = self.clipSize
	-- what's left after the clip
	self.maxAmmo = 60
	self.ammo = self.maxAmmo
	self.reloading = false
	self.reloadDelay = 1
	-- is the trigger held
	self.triggered = false

	--[[ fire blank shot. this is done for the scenario when the player is still holding
	the mouse button while he switches from melee to ranged weapon for the first time ]]
	self:attack()
	self:afterAttack()
end

function Gun:addAmmo(amount)
	self.ammo = math.min(self.ammo + amount, self.maxAmmo)
end

function Gun:isEmpty()
	return self.loadedAmmo + self.ammo <= 0
end

function Gun:attack()
	self.triggered = true

	if not self.reloading and not self.attacking then
		-- if clip is empty
		if self.loadedAmmo <= 0 then
			self:reload()
		else
			self.attacking = true
			self.handle = game.timer.addPeriodic(self.fireRate, self:fireProjectile())
		end
	end
end

function Gun:afterAttack()
	game.timer.cancel(self.handle)
	self.attacking = false
	self.triggered = false
end

function Gun:fireProjectile()
	return function()
		-- if clip is empty
		if self.loadedAmmo <= 0 then
			-- can't fire
			self.attacking = false
			self:reload()
			return false
		else
			self.loadedAmmo = self.loadedAmmo - 1
			-- fire the projectile towards the mouse
			Projectile:new(self, mouse.getPosition() + vector.new(camera._x, camera._y),
				game.collider:addPoint((vector.new(self.shape:center()) + vector.new(10 * self.owner.direction, 0)):unpack()))
			speakers:playSoundEffect('fireProjectile.wav')
		end
	end
end

function Gun:reload()
	if self.ammo <= 0 then return end
	self.reloading = true
	self.loadingHandle = game.timer.add(self.reloadDelay, function()
		-- reload a full clip or what is left
		self.loadedAmmo = math.min(self.ammo, self.clipSize)
		self.ammo = math.max(self.ammo - self.clipSize, 0)
		self.reloading = false
		-- keep firing if the trigger is still held
		if self.triggered then self:attack() end
	end)
end

function Gun:safe()
	self:afterAttack()
	self:abortReload()
end

function Gun:abortReload()
	if self.reloading then
		game.timer.cancel(self.loadingHandle)
		self.reloading = false
	end
end

function Gun:destroy()
	self:safe()
	Weapon.destroy(self)
end

function Gun:draw()
end