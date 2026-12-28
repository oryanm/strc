level = {}

-- the turtle wins the level by getting its center past this point
level.finish = 6150
level.length = level.finish + 800

-- the debug level: it goes on forever, nobody dies and the only enemies are those from the spawner
level.endless = false

-- a wave never runs out of enemies. it only ends once the turtle gets past `ends`
-- delay: average seconds between enemies, crowd: most enemies alive at once
-- first: who comes before the random ones, to show what's new
level.waves =
{
	{ ends = 1650, delay = 3.5, crowd = 5, first = { 'grunt', 'grunt', 'rat' }, enemies = { 'grunt', 'grunt', 'rat' } },
	{ ends = 3150, delay = 3.6, crowd = 7, first = { 'tank' }, enemies = { 'grunt', 'grunt', 'runner', 'rat' } },
	{ ends = 4650, delay = 3.0, crowd = 8, first = { 'pig', 'rat' }, enemies = { 'grunt', 'grunt', 'runner', 'pig', 'pig', 'rat' } },
	{ ends = level.finish, delay = 2.4, crowd = 10, first = { 'rat', 'tank' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'rat', 'tank' } }
}

function level:start()
	-- nothing attacks until the cat first rides the turtle
	self.started = false
	self:startWave(1)
end

function level:startWave(number)
	self.wave = number
	self.waveTime = 0
	self.spawnTime = 1
	self.spawned = 0
end

function level:update(dt)
	self.started = self.started or game.turtle.forces[WALK] ~= nil
	if self.endless then return end

	local x = game.turtle.shape:center()

	if x >= self.finish then
		game:finish('won')
		return
	end

	if not self.started then return end

	self.waveTime = self.waveTime + dt
	if x >= self.waves[self.wave].ends then
		self:startWave(self.wave + 1)
	end

	self:spawnEnemies(dt)
end

function level:spawnEnemies(dt)
	local wave = self.waves[self.wave]
	self.spawnTime = self.spawnTime - dt

	if self.spawnTime <= 0 and Enemy.crowd() < wave.crowd then
		self.spawned = self.spawned + 1
		Enemy.spawn(wave.first[self.spawned] or wave.enemies[math.random(#wave.enemies)])
		self.spawnTime = wave.delay * (0.6 + 0.8 * math.random())
	end
end

function level:draw()
	local ground = game:groundLevel()

	love.graphics.setColor(1, 1, 1)
	love.graphics.draw(pointer, 0, 200)
	if self.endless then return end

	-- a signpost where each wave ends
	for i = 1, #self.waves - 1 do
		local x = self.waves[i].ends
		love.graphics.setColor(0.35, 0.25, 0.18)
		love.graphics.rectangle('fill', x - 2, ground - 60, 4, 60)
		love.graphics.rectangle('fill', x - 32, ground - 78, 64, 22)
		love.graphics.setColor(1, 1, 1)
		love.graphics.printf('Wave ' .. i + 1, x - 32, ground - 74, 64, 'center')
	end

	-- the finish line
	for row = 0, 17 do
		for column = 0, 1 do
			local shade = (row + column) % 2 == 0 and 1 or 0.1
			love.graphics.setColor(shade, shade, shade)
			love.graphics.rectangle('fill', self.finish + column * 10, ground - 180 + row * 10, 10, 10)
		end
	end

	love.graphics.setColor(1, 1, 1)
end
