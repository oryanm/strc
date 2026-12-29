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

	-- how long the cat has been off the ground. it drops in at the start of the level
	self.airTime = JUMP_GRACE
	-- how long the current jump has been pushing the cat up. 0 if it didn't jump since it landed
	self.jumpTime = 0
	self.holdingJump = false
	-- how strong the current jump was when it started
	self.jumpForce = 0
	-- how much longer the cat jumps if it gets the chance
	self.jumpWanted = 0

	self.weapons.long = Gun:new(self)
	game.collider:addToGroup('Cats', self.weapons.long.shape)
	-- what it can fight with on foot, and which of them it uses. it starts with the newest
	self.arsenal = {}
	for i, kind in ipairs(level.arsenal) do
		self.arsenal[i] = MELEE_WEAPONS[kind]:new(self)
		self.weapons[kind] = self.arsenal[i]
		game.collider:addToGroup('Cats', self.arsenal[i].shape)
	end
	self.melee = self.arsenal[#self.arsenal]
	self.weapon = self.melee
	self.switching = false

	-- set the trail
	self.trail = {}
	self.maxSizeOfTrail = 100

	self.paralyzed = false
	-- the speed at which something just threw the cat
	self.thrown = nil
	self.locked = false
	-- the direction to get off the turtle once the cat lands on it
	self.leaving = nil
	-- jumping off the turtle ends with a pounce on whoever is below
	self.pouncing = false
	-- how much longer nothing can hurt the cat, and how much longer it hits twice as hard
	self.safeTime = 0
	self.powerTime = 0
	-- how tall its picture is. 1 is normal
	self.stretch = 1
end

function Cat:update(dt)
	self.safeTime = math.max(self.safeTime - dt, 0)
	self.powerTime = math.max(self.powerTime - dt, 0)
	if self.leaving and self.locked and self:canJump() then
		if self.leaving == DIRECTION.RIGHT then self:moveRight() else self:moveLeft() end
	end
	if self.jumpWanted > 0 then self:tryToJump() end
	-- not in the middle of a swing, or nobody would wait for the hammer
	if self.switching and self.melee.ready then self:takeNextMelee() end
	self.jumpWanted = self.jumpWanted - dt
	self:limitJump(dt)
	local catchUp = UNLOCK_DISTANCE / UNLOCK_SLIDE_STEPS
	self.slide = self.slide - math.clamp(self.slide, -catchUp, catchUp)
	-- back to normal, but not forever by smaller and smaller bits
	self.stretch = 1 + (self.stretch - 1) * 0.85
	if math.abs(self.stretch - 1) < 0.02 then self.stretch = 1 end
	local previousX = self.shape:center()
	LivingObject.update(self, dt)
	self.airTime = self.airTime + dt
	self:checkForLock(previousX)
	if self.locked then
		-- face whatever the player is aiming at
		self:face(mouse.getPosition().x + camera._x < self.shape:center() and DIRECTION.LEFT or DIRECTION.RIGHT)
	end
	self:addTrail()
end

function Cat:calculateAcceleration()
	local acceleration = LivingObject.calculateAcceleration(self)
	if self.airTime > 0 and self.speed.y > 0 and not self.thrown then
		acceleration.y = acceleration.y + GRAVITY_FORCE * (FALL_GRAVITY - 1)
	end
	return acceleration
end

-- while it's thrown nothing slows the cat down, only gravity
function Cat:calculateSpeed(dt, acceleration)
	if self:isDrifting() then self.speed.x = self.speed.x * AIR_FRICTION end

	local speed = LivingObject.calculateSpeed(self, dt, acceleration)
	if self.thrown then
		speed.x = self.thrown.x
		-- the push up only counts once
		speed.y = self.thrown.y or speed.y
		self.thrown.y = nil
	end
	return speed
end

-- in the air without anybody steering. a leap off the turtle has to get over the side of the shell
function Cat:isDrifting()
	return self.airTime > 0 and not self.pouncing and not self.paralyzed
		and not self.forces[MOVE_LEFT] and not self.forces[MOVE_RIGHT]
end

function Cat:calculatePositionDelta(dt, acceleration)
	return self:boundToScreen(
		LivingObject.calculatePositionDelta(self, dt, acceleration))
end

-- bound the cat in the screen (horizontally)
-- vertically the cat will be bounded by earth and gravity
function Cat:boundToScreen(positionDelta)
	local x1, _, x2 = self.shape:bbox()
	-- the camera might have left the cat behind, so this can also move it back in
	local x = math.clamp(positionDelta.x, camera._x - x1, camera._x + game:screenWidth() - x2)

	if x ~= positionDelta.x then
		positionDelta.x = x
		-- reverse and reduce speed
		self.speed.x = -RESTITUTION*self.speed.x
	end

	return positionDelta
end

-- the cat locks on to the turtle anywhere above the center of the shell.
-- from there it slides to the middle, no matter where it was running
function Cat:checkForLock(previousX)
	local x, y = game.turtle.shape:center()

	if self.locked then
		local _, catY = self.shape:center()
		self:moveTo(previousX + math.clamp(x - previousX, -LOCK_SLIDE, LOCK_SLIDE), catY)
	end

	local inLockZone = self.shape:intersectsRay(x, y, 0, -1)
	if inLockZone and not self.locked then self:lock() end
	self.locked = inLockZone
end

function Cat:lock()
	self.leaving = nil
	self.pouncing = false
	self.thrown = nil
	self.melee:safe()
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
	local x1, y1 = self.shape:bbox()
	local width, height = cati:getDimensions()
	love.graphics.setColor(1, 1, 1, self.safeTime * 12 % 1 > 0.5 and 0.4 or 1)
	-- the feet stay on the ground. the picture faces right, so flip it to face left
	love.graphics.draw(cati, math.floor(x1) + width / 2, math.floor(y1) + height, 0,
		self.direction / self.stretch, self.stretch, width / 2, height)
	love.graphics.setColor(1, 1, 1)
	self:drawPounce()
end

-- the cat stands on the flat top of the shell. it slides off the sides, unless it's on its way up
function Cat:touchShell()
	local turtleX = game.turtle.shape:center()
	local x, y = self.shape:center()
	local left, _, right, feet = self.shape:bbox()
	local side = x < turtleX and -1 or 1
	local distance, height = math.abs(x - turtleX), game:groundLevel() - feet
	-- all of its feet have to fit on top
	local top, rim = turtleBody.top - 10, turtleBody.rim

	if distance <= top then
		return LivingObject.collide(self, game.turtle, vector.new(0, height - turtleBody.height))
	end

	-- the side of the shell for the middle of the cat: from the edge of the top to where it stands next to the turtle
	local bottom = turtleBody.halfWidth + (right - left) / 2
	local slope = (turtleBody.height - rim) / (bottom - top)
	local climbing = self.speed.x * side < -30 and height >= rim
	self.forces[TURTLE] = nil

	if climbing then
		local missing = turtleBody.height - slope * (distance - top) - height
		if missing > 0 then
			self:moveTo(x, y - missing)
			-- a jump goes on
			self.speed.y = math.min(self.speed.y, 0)
		end
	else
		local edge = math.min(top + (turtleBody.height - height) / slope, bottom)
		if edge > distance then
			self:moveTo(turtleX + side * edge, y)
			self.speed.x = side * math.max(self.speed.x * side, 0)
		end
	end
end

function Cat:collide(otherObject, push)
	local side
	local falling = self.airTime > 0 and self.speed.y or 0
	if otherObject == game.turtle then
		-- the shell stops a thrown cat, so it doesn't end up on top
		if self.thrown then self.thrown, self.speed.x = nil, 0 end
		side = self:touchShell()
	else
		side = LivingObject.collide(self, otherObject, push)
	end

	if side == "UP" then
		self:squash(falling)
		-- reset jumping
		self.jumpTime = 0
		self.airTime = 0

		if otherObject == game.turtle then
			-- start walking
			game.turtle.forces[WALK] = FORCES.WALK
			self.forces[RIDE] = FORCES.RIDE
		end
	end

	if self:isHostileTo(otherObject) then
		-- nobody carries the cat
		self.forces[otherObject.name] = nil
	end
end

-- the faster it lands, the flatter it gets. only the picture, not the shape it collides with
function Cat:squash(speed)
	local stretch = 1 - (1 - LANDING_SQUASH) * math.clamp(speed / 1300, 0, 1)
	-- a step or a bump doesn't count
	if stretch >= 0.9 then return end

	self.stretch = stretch
	self:kickUpDust(math.ceil(14 * (1 - stretch)))
end

function Cat:kickUpDust(count)
	local x = self.shape:center() + self.slide
	local _, _, _, feet = self.shape:bbox()
	effects:dust(x, feet, count)
end

-- it's too soft to hurt anybody without its claws, but whoever it runs into gets out of its way
function Cat:strike(otherObject)
	if self.pouncing and otherObject ~= game.turtle then self:pounce() end
	if self:isHostileTo(otherObject) then otherObject:suffer(self) end
end

function Cat:bump(attacker)
	-- the turtle holds the cat in place
	if not self.locked and not self.pouncing and self.safeTime == 0 then LivingObject.bump(self, attacker) end
end

function Cat:rebound(otherObject)
	LivingObject.rebound(self, otherObject)

	if otherObject == game.turtle and not self.locked then self:stopRiding() end
end

function Cat:stopRiding()
	game.turtle.forces[WALK] = nil
	self.forces[RIDE] = nil
end

function Cat:takeHit(damage)
	if self.dead then return end

	-- while the cat rides, the turtle takes the damage
	if self.locked then
		game.turtle:takeHit(damage)
		return
	end

	if damage == 0 or self.safeTime > 0 or self.pouncing then return end

	LivingObject.takeHit(self, damage)
	self.safeTime = HIT_SAFE_TIME
	gamepad:rumble(0.5, 0.2)
	-- small bites don't stop the cat
	if damage >= 5 then self:paralyze(HIT_PARALYZE_TIME) end
end

function Cat:throw(direction)
	self.thrown = { x = direction * THROW_SPEED.x, y = -THROW_SPEED.y }
	self:paralyze(THROW_TIME)
end

-- hurt everybody around and throw them away from the turtle
function Cat:pounce()
	self.pouncing = false
	self.safeTime = HIT_SAFE_TIME
	local x, y = self.shape:center()
	self.pounceTime, self.pounceX = game.time, x
	speakers:hitSound()
	game:shake(POUNCE_SHAKE)
	self:kickUpDust(10)

	for _, enemy in ipairs(Enemy.all()) do
		local enemyX, enemyY = enemy.shape:center()
		if math.abs(enemyX - x) < POUNCE_RANGE and math.abs(enemyY - y) < POUNCE_RANGE / 2 then
			local away = enemyX < game.turtle.shape:center() and -1 or 1
			game:freeze(POUNCE_FREEZE)
			enemy.speed = vector.new(away * 300, -700) * (enemy.kind.steady or 1)
			enemy:takeHit(POUNCE_DAMAGE * self:strength(), 'pounce')
		end
	end
end

-- a wave of dust going out from where the cat landed
function Cat:drawPounce()
	local age = self.pounceTime and (game.time - self.pounceTime) / 0.25 or 1
	if age >= 1 then return end

	local reach, ground = POUNCE_RANGE * math.sqrt(age), game:groundLevel()
	-- it stays where the cat landed, also between two steps
	local x = self.pounceX - self:drawOffset()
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

function Cat:powerUp(time)
	self.powerTime = time
end

function Cat:strength()
	return self.powerTime > 0 and 2 or 1
end

function Cat:die()
	if level.endless then return self:revive() end

	LivingObject.die(self)
	game:finish('lost')
end

function Cat:paralyze(time)
	self.paralyzed = true
	-- the latest one decides how long it lasts
	if self.paralyzeHandle then game.timer.cancel(self.paralyzeHandle) end
	self.paralyzeHandle = game.timer.add(time, function()
		self.paralyzed = false
		self.thrown = nil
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

	if self.locked then
		if self:canJump() then self:unlock(direction) else self.leaving = direction end
	end

	self.forces[force.key] = force
	self:face(direction)
end

function Cat:unlock(direction)
	local x = game.turtle.shape:center()
	local cx, cy = self.shape:center()
	-- launch cat off of turtle
	self:moveTo(x + UNLOCK_DISTANCE * direction, cy)
	self.slide = cx - self.shape:center()
	self:startJump(FORCES.DISMOUNT)
	self.holdingJump = true
	game.timer.add(MAX_JUMP_TIME, function() self:afterJump() end)
	-- release the trigger and switch weapons
	self.weapon:safe()
	self.weapon = self.melee
	self.locked = false
	self.leaving = nil
	-- it might be just above the shell already, and then nothing else stops the turtle
	self:stopRiding()
	self.pouncing = true
end

function Cat:jump()
	self.holdingJump = true
	self.jumpWanted = JUMP_MEMORY
	self:tryToJump()
end

function Cat:tryToJump()
	if not self.paralyzed and self:canJump() then
		self:startJump(FORCES.JUMP)
	end
end

function Cat:canJump()
	return self.jumpTime == 0 and self.airTime < JUMP_GRACE
end

function Cat:startJump(force)
	self.forces[JUMP] = force
	self.jumpForce = force.y
	self.jumpWanted = 0
	-- every jump is as high, also in the middle of a fall or a bounce
	self.speed.y = 0
	self.stretch = JUMP_STRETCH
	self:kickUpDust(3)
	speakers:jumpSound()
end

function Cat:switchMelee()
	self.switching = true
end

function Cat:nextMelee()
	for i, weapon in ipairs(self.arsenal) do
		if weapon == self.melee then return self.arsenal[i % #self.arsenal + 1] end
	end
end

function Cat:takeNextMelee()
	self.switching = false
	local previous = self.melee
	self.melee = self:nextMelee()
	-- on the turtle it keeps the gun
	if self.weapon == previous then self.weapon = self.melee end
end

function Cat:reload()
	self.weapon:reload()
end

function Cat:afterMoveRight()
	if self.leaving == DIRECTION.RIGHT then self.leaving = nil end
	self.forces[MOVE_RIGHT] = nil
end

function Cat:afterMoveLeft()
	if self.leaving == DIRECTION.LEFT then self.leaving = nil end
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
