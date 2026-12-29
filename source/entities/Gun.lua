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
	self.reloading = false
	self.reloadDelay = 1
	self.triggered = false
	self.nextShot = 0
end

function Gun:attack()
	self.triggered = true
	if self.reloading or self.attacking then return end
	if self.loadedAmmo <= 0 then return self:reload() end

	self.attacking = true
	if game.time >= self.nextShot then
		self.owner:faceAim()
		self:fireProjectile()
	end
	self.handle = game.timer.addPeriodic(self.fireRate, function() return self:fireProjectile() end)
end

function Gun:stopFiring()
	if self.handle then game.timer.cancel(self.handle) end
	self.handle = nil
	self.attacking = false
end

function Gun:afterAttack()
	self:stopFiring()
	self.triggered = false
end

function Gun:muzzle()
	return vector.new(self.shape:center()) + vector.new(10 * self.owner.direction, 0)
end

function Gun:target()
	return mouse.getPosition() + vector.new(camera._x, camera._y)
end

function Gun:blockedAt()
	local muzzle = self:muzzle()
	local path = self:target() - muzzle
	local hit = game.turtle:findHit(muzzle, path)

	return hit and muzzle + path * hit
end

function Gun:fireProjectile()
	if self.loadedAmmo <= 0 then
		self:reload()
		return false
	end

	self.loadedAmmo = self.loadedAmmo - 1
	self.nextShot = game.time + self.fireRate
	Projectile:new(self, self:target(), game.collider:addPoint(self:muzzle():unpack()))
	speakers:playSoundEffect('fireProjectile.wav')
end

function Gun:reload()
	if self.reloading or self.loadedAmmo >= self.clipSize then return end

	self:stopFiring()
	self.reloading = true
	self.reloadStart = game.time
	self.loadingHandle = game.timer.add(self.reloadDelay, function()
		self.loadedAmmo = self.clipSize
		self.reloading = false
		if self.triggered then self:attack() end
	end)
end

function Gun:reloadProgress()
	return math.clamp((game.time - self.reloadStart) / self.reloadDelay, 0, 1)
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