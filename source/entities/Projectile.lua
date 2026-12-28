Projectile = class('Projectile', GameObject)
Projectile.sequence = 0

function Projectile:initialize(owner, target, shape)
	Projectile.sequence = Projectile.sequence + 1
	GameObject.initialize(self, 'Projectile' .. '#' .. Projectile.sequence,
		shape or game.collider:addPoint(camera._x + 100, camera._y + 300))
	-- it looks for whoever it hits by itself
	game.collider:setGhost(self.shape)
	self.team = owner.team
	self.damage = 10 * owner.owner:strength()
	-- a bullet barely moves whoever it hits
	self.knockback = 0.02
	-- the position self wants to go to
	self.target = target
	self.range = PROJECTILE_RANGE
	self.startingPosition = vector.new(self.shape:center())
	-- a step is the product of the normalized direction vector and the projectile speed
	-- i.e the projectile takes a step every frame in said direction and speed
	self.step = (self.target - self.startingPosition):normalized()*PROJECTILE_SPEED
end

function Projectile:update(dt)
	local position, step = vector.new(self.shape:center()), self.step * dt
	local victim, hit = self:findVictim(position, step)

	if victim then victim:suffer(self) end
	if hit or position:dist(self.startingPosition) > self.range or position.y > game:groundLevel() then
		self:destroy()
	else
		-- move towards the target
		self.shape:move(step:unpack())
	end
end

-- a step is long enough to jump over a rat or the corner of the shell, so look at all of it.
-- returns the first enemy on the way, and whether anything is. the shell protects whoever hides behind it
function Projectile:findVictim(position, step)
	local victim
	local nearest = game.turtle:findHit(position, step)

	for _, enemy in ipairs(Enemy.all()) do
		local hit = enemy:findHit(position, step)
		if hit and (not nearest or hit < nearest) then victim, nearest = enemy, hit end
	end

	return victim, nearest ~= nil
end

function Projectile:draw()
	local x, y = self.shape:center()
	local tail = self.step * 0.02
	love.graphics.setLineWidth(3)
	love.graphics.setColor(1, 0.93, 0.35)
	love.graphics.line(x - tail.x, y - tail.y, x, y)
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end
