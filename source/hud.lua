hud = {}
hud.margin = 12
hud.mapWidth = 400

function hud:load()
	self.font = love.graphics.newFont(13)
	self.titleFont = love.graphics.newFont(36)
	love.graphics.setFont(self.font)
end

-- drawn in front of the camera, in screen coordinates
function hud:draw()
	if game.state == 'title' then return end

	if game.cat and game.turtle then
		if level.endless then spawner:draw() else self:drawMap() end
		self:drawWeapon()
	end

	-- the menu has a title of its own
	if menu:isOpen() then return end

	if game.state == 'playing' then
		self:drawCrosshair()
		self:drawBlockedAim()
		self:drawReload()
		self:print(self:hint(), 0, 62, canvas.size.x, 'center')
	end

	if not level.started then
		self:drawTitle('Get on the turtle', 1)
		self:drawNews()
	elseif level.waveTime < 2.5 and not level.endless then
		self:drawTitle(level.boss and level.boss.kind.title or 'Wave ' .. level.wave, math.min(1, 2.5 - level.waveTime))
	end

	love.graphics.setColor(1, 1, 1)
end

-- the newest weapon, and how to get back to the others
function hud:drawNews()
	-- the level before might have had it already
	local before = level.all[level.number - 1]
	local news = game.cat.arsenal[#game.cat.arsenal].news
	if not news or before and #before.arsenal == #level.arsenal then return end
	self:print(string.format('%s\n%s switches weapons.', news, self:switchKey()), 0, 160, canvas.size.x, 'center')
end

function hud:switchKey()
	return gamepad.active and 'B' or 'Q'
end

-- what to do about enemies the gun can't handle, by what the cat fights with on foot
local HINTS =
{
	claws =
	{
		tank = "A tank blocks the turtle. Jump off, dodge its charge and claw it while it's dizzy!",
		clinger = 'Something clings to the shell. It slows the turtle down and drains it. Jump off and claw it!',
		shield = 'Bullets bounce off a shield. Jump over it and claw from behind!'
	},
	hammer =
	{
		tank = 'A tank blocks the turtle. Jump off and hammer its plates off, then the gun can hurt it!',
		clinger = 'Something clings to the shell. It slows the turtle down and drains it. Jump off and hit it!',
		shield = 'Bullets bounce off a shield. Jump off and break it with the hammer!'
	}
}

function hud:hint()
	if not game.cat.locked then return '' end
	local hints = HINTS[game.cat.melee.attackKind]

	if game.turtle:isBlocked() then
		return RatKing.isHere() and "The Rat King blocks the turtle. Jump off, dodge its leap and hit it while it's dizzy!" or hints.tank
	elseif game.turtle:countClingers() > 0 then
		return hints.clinger
	elseif ShieldCarrier.isAnyBlocking() then
		return hints.shield
	end

	return ''
end

-- where the turtle is in the level and how many waves are ahead
function hud:drawMap()
	local x, y, height = (canvas.size.x - self.mapWidth) / 2, self.margin + 4, 8
	local function position(levelX) return x + self.mapWidth * math.clamp(levelX / level.finish, 0, 1) end

	love.graphics.setColor(0, 0, 0, 0.45)
	love.graphics.rectangle('fill', x, y, self.mapWidth, height)

	local turtleX = position((game.turtle.shape:center()))
	love.graphics.setColor(0.55, 0.80, 0.10)
	love.graphics.rectangle('fill', x, y, turtleX - x, height)

	love.graphics.setColor(1, 1, 1)
	for _, wave in ipairs(level.waves) do
		love.graphics.rectangle('fill', position(wave.ends) - 1, y - 4, 2, height + 8)
	end
	if level.waves[#level.waves].boss then
		RatKing.drawCrown(x + self.mapWidth + 16, y + height + 3, 20)
		love.graphics.setColor(1, 1, 1)
	end
	love.graphics.circle('fill', turtleX, y + height / 2, 7)
	love.graphics.setColor(0.35, 0.55, 0.05)
	love.graphics.circle('fill', turtleX, y + height / 2, 5)

	self:print(string.format('Level %d, wave %d of %d', level.number, level.wave, #level.waves), x, y + height + 6, self.mapWidth, 'center')
end

function hud:drawWeapon()
	local cat, gun = game.cat, game.cat.weapons.long
	local text = cat.melee.label

	if #cat.arsenal > 1 then
		text = string.format('%s (%s: %s)', text, self:switchKey(), cat:nextMelee().label)
	end
	if cat.weapon == gun then
		local onFoot = #cat.arsenal > 1 and '\nOn foot: ' .. text or ''
		text = (gun.reloading and 'Gun: reloading' or string.format('Gun: %d / %d', gun.loadedAmmo, gun.clipSize)) .. onFoot
	end

	if cat.powerTime > 0 then
		text = text .. string.format('\nDouble damage: %ds', math.ceil(cat.powerTime))
	end

	-- below the spawner in the debug level
	self:print(text, self.margin, level.endless and 82 or self.margin, 260, 'left')
end

-- where the gun points, when there's no mouse to show it
function hud:drawCrosshair()
	local target = gamepad:pointer()
	if not target or game.cat.weapon ~= game.cat.weapons.long then return end

	for _, stroke in ipairs({ { 4, 0 }, { 2, 1 } }) do
		love.graphics.setLineWidth(stroke[1])
		love.graphics.setColor(stroke[2], stroke[2], stroke[2], 0.8)
		love.graphics.circle('line', target.x, target.y, 8)
		love.graphics.line(target.x - 13, target.y, target.x + 13, target.y)
		love.graphics.line(target.x, target.y - 13, target.x, target.y + 13)
	end
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end

-- a no entry sign on the mouse and a line to the shell, when the turtle is in the way of the shot
function hud:drawBlockedAim()
	local gun = game.cat.weapons.long
	local hit = game.cat.weapon == gun and gun:blockedAt()
	if not hit then return end

	local corner = vector.new(camera.viewX, camera.viewY)
	local target = mouse.getPosition()
	hit = hit - corner

	-- dark and wide below, red and thin above, so it can be seen over anything
	for _, stroke in ipairs({ { 5, 0.15, 0, 0, 0.6 }, { 2.5, 1, 0.25, 0.2, 1 } }) do
		love.graphics.setLineWidth(stroke[1])
		love.graphics.setColor(stroke[2], stroke[3], stroke[4], stroke[5])

		self:drawDashes(gun:muzzle() - corner, hit)
		love.graphics.line(hit.x - 6, hit.y - 6, hit.x + 6, hit.y + 6)
		love.graphics.line(hit.x - 6, hit.y + 6, hit.x + 6, hit.y - 6)

		love.graphics.circle('line', target.x, target.y, 13)
		love.graphics.line(target.x - 9, target.y - 9, target.x + 9, target.y + 9)
	end

	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end

-- a ring around the mouse, which closes when the gun is ready
function hud:drawReload()
	local gun = game.cat.weapons.long
	if not gun.reloading then return end

	local target, radius = mouse.getPosition(), 21
	local top, done = -math.pi / 2, gun:reloadProgress()

	love.graphics.setLineWidth(8)
	love.graphics.setColor(0, 0, 0, 0.55)
	love.graphics.circle('line', target.x, target.y, radius)
	love.graphics.setLineWidth(5)
	love.graphics.setColor(1, 0.93, 0.35)
	love.graphics.arc('line', 'open', target.x, target.y, radius, top, top + 2 * math.pi * done, 48)

	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end

function hud:drawDashes(from, to)
	local direction, length = (to - from):normalized(), from:dist(to)
	for start = 0, length, 12 do
		local a, b = from + direction * start, from + direction * math.min(start + 7, length)
		love.graphics.line(a.x, a.y, b.x, b.y)
	end
end

function hud:drawTitle(title, alpha)
	love.graphics.setFont(self.titleFont)
	self:print(title, 0, 110, canvas.size.x, 'center', alpha)
	love.graphics.setFont(self.font)
end

-- white text with a shadow, so it can be read over anything
function hud:print(text, x, y, width, align, alpha)
	love.graphics.setColor(0, 0, 0, 0.7 * (alpha or 1))
	love.graphics.printf(text, x + 1, y + 1, width, align)
	love.graphics.setColor(1, 1, 1, alpha or 1)
	love.graphics.printf(text, x, y, width, align)
end
