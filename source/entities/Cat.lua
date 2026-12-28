Cat = class('Cat', LivingObject)
Cat:include(Trailable)

function Cat:initialize(shape)
	LivingObject.initialize(self, 'Cat', shape or
		game.collider:addRectangle(400, 100, 44, 67))
	game.collider:addToGroup('Cats', self.shape)
	self.forces[GRAVITY] = FORCES.GRAVITY
	self:setHealth(100)
	-- touching enemies only hurts the cat
	self.damage = 0
	self.direction = DIRECTION.RIGHT
	self.team = TEAMS.GOODSIDE

	-- the time cat has been in the air
	self.jumpTime = 0
	self.holdingJump = false
	-- how strong the current jump was when it started
	self.jumpForce = 0

	self.weapons.long = Gun:new(self)
	game.collider:addToGroup('Cats', self.weapons.long.shape)
	self.weapons.melee = MeleeWeapon:new(self)
	game.collider:addToGroup('Cats', self.weapons.melee.shape)
	self.weapon = self.weapons.melee

	-- set the trail
	self.trail = {}
	self.maxSizeOfTrail = 100

	self.paralyzed = false
	self.locked = false
end

function Cat:update(dt)
	self:limitJump(dt)
	LivingObject.update(self, dt)
	self:checkForLock()
	if self.locked then
		-- face whatever the player is aiming at
		self:face(mouse.getPosition().x + camera._x < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT)
	end
	self:addTrail()
end

function Cat:calculatePositionDelta(dt, acceleration)
	return self:boundToScreen(
		LivingObject.calculatePositionDelta(self, dt, acceleration))
end

-- bound the cat in the screen (horizontally)
-- vertically the cat will be bounded by earth and gravity
function Cat:boundToScreen(positionDelta)
	local x1, y1, x2, y2 = self.shape:bbox()

	-- if out of bounds
	if ((x1 + positionDelta.x) < camera._x) or
		((x2 + positionDelta.x) > (camera._x + game:screenWidth())) then
		-- reverse and reduce speed
		self.speed.x = -RESTITUTION*self.speed.x
		-- bump cat back against the screen
		positionDelta.x = self.speed.x > 0 and 1 or -1
	end

	return positionDelta
end

-- the cat locks on to the turtle anywhere above the center of the shell
function Cat:checkForLock()
	local x, y = game.turtle.shape:center()
	local inLockZone = self.shape:intersectsRay(x, y, 0, -1)

	if inLockZone then
		if not self.locked then self:lock() end
		local _, cy = self.shape:center()
		self:moveTo(x, cy)
	end

	self.locked = inLockZone
end

function Cat:lock()
	self.weapon = self.weapons.long

	-- the turtle pays for the damage the cat took on foot, but never with its life
	local turtle = game.turtle
	local healing = math.min(self.maxHealth - self.health, turtle.health - 1)
	self.health = self.health + healing
	turtle.health = turtle.health - healing
end

function Cat:face(direction)
	if self.direction == direction then return end
	self.direction = direction

	for _, weapon in pairs(self.weapons) do
		weapon:followOwner()
	end
end

function Cat:limitJump(dt)
	if (self.forces[JUMP] ~= nil) then
		-- update jump time when jumping
		self.jumpTime = self.jumpTime + dt
		-- by the time self.jumpTime is 10%,20%,..,100% of MAX_JUMP_TIME
		-- this will reduce the jump force by 10%,20%,..,100%
		local y = self.forces[JUMP].y - ((self.jumpForce * dt) / MAX_JUMP_TIME)
		self.forces[JUMP] = vector.new(self.forces[JUMP].x, y)

		-- stop jump force when max jump time reached, or sooner if the player let go.
		-- landing resets the jump time, so a used up force has to stop the jump too
		if y >= 0 or self.jumpTime > (self.holdingJump and MAX_JUMP_TIME or MIN_JUMP_TIME) then
			self.forces[JUMP] = nil
		end
	end
end

function Cat:draw()
	local x1, y1, x2 = self.shape:bbox()
	-- the picture faces right. flip it around its left edge to face left
	local x = self.direction == DIRECTION.RIGHT and x1 or x2
	love.graphics.setColor(1, 1, 1)
	love.graphics.draw(cati, math.floor(x), math.floor(y1), 0, self.direction, 1)
end

function Cat:collide(otherObject)
	if LivingObject.collide(self, otherObject) == "UP" then
		-- reset jumping
		self.jumpTime = 0

		if otherObject == game.turtle then
			-- start walking
			game.turtle.forces[WALK] = FORCES.WALK
			self.forces[RIDE] = FORCES.RIDE
		end
	end

	if self:isHostileTo(otherObject) then
		-- bump back, unless the turtle holds the cat in place
		self.forces[otherObject.name] = not self.locked and self:calculateBump(otherObject) or nil
	end
end

function Cat:rebound(otherObject)
	-- remove otherObject's force on self
	self.forces[otherObject.name] = nil

	if otherObject == game.turtle and not self.locked then
		-- stop walking
		game.turtle.forces[WALK] = nil
		self.forces[RIDE] = nil
	elseif self:isHostileTo(otherObject) and not otherObject.dead then
		self:takeHit(otherObject.damage)
	end
end

function Cat:takeHit(damage)
	if self.dead then return end

	-- while the cat rides, the turtle takes the damage
	if self.locked then
		game.turtle:takeHit(damage)
		return
	end

	LivingObject.takeHit(self, damage)
	self:paralyze()
end

function Cat:die()
	LivingObject.die(self)
	game:finish('lost')
end

function Cat:paralyze()
	-- paralyze self for HIT_PARALYZE_TIME
	self.paralyzed = true
	game.timer.add(HIT_PARALYZE_TIME, function()
		self.paralyzed = false
		if not self.locked then keyboard:resumeRunning() end
	end)

	-- disable all player applied forces
	for _, force in pairs(PLAYER_APPLIED_FORCES) do
		self.forces[force.key] = nil
	end
end

function Cat:destroy()
	LivingObject.destroy(self)
	game.cat = nil
end

function Cat:moveRight()
	self:run(DIRECTION.RIGHT, FORCES.MOVE_RIGHT)
end

function Cat:moveLeft()
	self:run(DIRECTION.LEFT, FORCES.MOVE_LEFT)
end

function Cat:run(direction, force)
	if self.paralyzed then return end

	if self.locked and self.jumpTime == 0 then
		self:unlock(direction)
	end

	self.forces[force.key] = force
	self:face(direction)
end

function Cat:unlock(direction)
	local x = game.turtle.shape:center()
	local _, cy = self.shape:center()
	-- launch cat off of turtle
	self:moveTo(x + 50 * direction, cy)
	self:startJump(FORCES.DISMOUNT)
	game.timer.add(MAX_JUMP_TIME, function() self:afterJump() end)
	-- release the trigger and switch weapons
	self.weapon:safe()
	self.weapon = self.weapons.melee
	self.locked = false
end

function Cat:jump()
	if not self.paralyzed and self.jumpTime == 0 then
		self:startJump(FORCES.JUMP)
	end
end

function Cat:startJump(force)
	self.forces[JUMP] = force
	self.jumpForce = force.y
	self.holdingJump = true
	speakers:jumpSound()
end

function Cat:reload()
	self.weapon:reload()
end

function Cat:afterMoveRight()
	self.forces[MOVE_RIGHT] = nil
end

function Cat:afterMoveLeft()
	self.forces[MOVE_LEFT] = nil
end

function Cat:afterJump()
	self.holdingJump = false
end

-- Trailable methods
function Cat:getTrail()
	return self.trail
end

function Cat:getMaxSizeOfTrail() return
	self.maxSizeOfTrail
end
