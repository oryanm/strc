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
	if game.cat and game.turtle then
		self:drawMap()
		self:drawWeapon()
	end

	if game.state == 'won' then
		self:drawMessage('Level clear!', string.format('%d:%02d, %d enemies killed, turtle at %d%%',
			math.floor(game.time / 60), math.floor(game.time % 60), game.kills,
			math.ceil(100 * game.turtle.health / game.turtle.maxHealth)), 'R to play again')
	elseif game.state == 'lost' then
		self:drawMessage('Game over', string.format('You reached wave %d of %d', level.wave, #level.waves),
			'R to try again')
	elseif game.paused then
		self:drawMessage('Paused', '', 'P to continue')
	elseif not level.started then
		self:drawTitle('Get on the turtle', 1)
	elseif level.waveTime < 2.5 then
		self:drawTitle('Wave ' .. level.wave, math.min(1, 2.5 - level.waveTime))
	end

	love.graphics.setColor(1, 1, 1)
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
	love.graphics.circle('fill', turtleX, y + height / 2, 7)
	love.graphics.setColor(0.35, 0.55, 0.05)
	love.graphics.circle('fill', turtleX, y + height / 2, 5)

	self:print(string.format('Wave %d of %d', level.wave, #level.waves), x, y + height + 6, self.mapWidth, 'center')
end

function hud:drawWeapon()
	local gun = game.cat.weapons.long
	local claws = game.cat.weapons.melee
	local text = string.format('Claws (gun: %d)', gun.loadedAmmo + gun.ammo)

	if game.cat.weapon == gun then
		text = gun.reloading and 'Gun: reloading' or
			gun:isEmpty() and 'Gun: empty. Claw enemies for ammo' or
			string.format('Gun: %d / %d', gun.loadedAmmo, gun.ammo)
	end

	if claws.lootTime and game.time - claws.lootTime < 1 then
		text = text .. '  +' .. claws.loot
	end

	self:print(text, self.margin, self.margin, 260, 'left')
end

function hud:drawTitle(title, alpha)
	love.graphics.setFont(self.titleFont)
	self:print(title, 0, 110, canvas.size.x, 'center', alpha)
	love.graphics.setFont(self.font)
end

function hud:drawMessage(title, text, prompt)
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.rectangle('fill', 0, 90, canvas.size.x, 140)
	self:drawTitle(title, 1)
	self:print(text, 0, 166, canvas.size.x, 'center')
	self:print(prompt, 0, 196, canvas.size.x, 'center')
end

-- white text with a shadow, so it can be read over anything
function hud:print(text, x, y, width, align, alpha)
	love.graphics.setColor(0, 0, 0, 0.7 * (alpha or 1))
	love.graphics.printf(text, x + 1, y + 1, width, align)
	love.graphics.setColor(1, 1, 1, alpha or 1)
	love.graphics.printf(text, x, y, width, align)
end
