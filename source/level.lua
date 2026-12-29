level = {}

-- the debug level: it goes on forever, nobody dies and the only enemies are those from the spawner
level.endless = false

-- finish: the turtle wins the level by getting its center past this point
-- a wave never runs out of enemies. it only ends once the turtle gets past `ends`
-- delay: average seconds between enemies, crowd: most enemies alive at once
-- boss: somebody who comes in when the wave starts. then the level ends when it's dead, and not at the finish
-- first: who comes before the random ones, to show what's new
-- arsenal: the MELEE_WEAPONS the cat has so far, the newest one last
-- sky and hills: the colors behind it, the hills from far to near
level.all =
{
	{
		finish = 6150,
		arsenal = { 'claws' },
		waves =
		{
			{ ends = 1650, delay = 3.5, crowd = 5, first = { 'grunt', 'grunt', 'rat' }, enemies = { 'grunt', 'grunt', 'rat' } },
			{ ends = 3150, delay = 3.6, crowd = 7, first = { 'tank' }, enemies = { 'grunt', 'grunt', 'runner', 'rat' } },
			{ ends = 4650, delay = 3.0, crowd = 8, first = { 'pig', 'rat' }, enemies = { 'grunt', 'grunt', 'runner', 'pig', 'pig', 'rat' } },
			{ ends = 6150, delay = 2.4, crowd = 10, first = { 'rat', 'tank' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'rat', 'tank' } }
		},
		sky = { 0.56, 0.71, 0.75 },
		hills = { { 0.42, 0.57, 0.60 }, { 0.33, 0.48, 0.47 } }
	},
	{
		finish = 6150,
		arsenal = { 'claws' },
		waves =
		{
			{ ends = 1650, delay = 3.5, crowd = 6, first = { 'clinger', 'grunt', 'clinger', 'clinger' }, enemies = { 'grunt', 'grunt', 'runner', 'clinger' } },
			{ ends = 3150, delay = 3.4, crowd = 7, first = { 'shield', 'grunt', 'shield' }, enemies = { 'grunt', 'runner', 'rat', 'shield', 'clinger' } },
			{ ends = 4650, delay = 3.0, crowd = 8, first = { 'pig', 'clinger', 'pig' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'shield', 'clinger' } },
			{ ends = 6150, delay = 2.4, crowd = 10, first = { 'shield', 'tank' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'clinger', 'clinger', 'shield', 'tank' } }
		},
		sky = { 0.93, 0.70, 0.52 },
		hills = { { 0.76, 0.50, 0.47 }, { 0.52, 0.36, 0.42 } }
	},
	{
		finish = 6150,
		arsenal = { 'claws', 'hammer' },
		waves =
		{
			{ ends = 1650, delay = 3.4, crowd = 6, first = { 'shield', 'grunt', 'shield' }, enemies = { 'grunt', 'grunt', 'rat', 'shield' } },
			{ ends = 3150, delay = 3.3, crowd = 7, first = { 'tank', 'shield' }, enemies = { 'grunt', 'runner', 'clinger', 'shield', 'shield' } },
			{ ends = 4650, delay = 2.8, crowd = 9, first = { 'pig', 'tank', 'pig' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'clinger', 'shield' } },
			{ ends = 6150, delay = 2.2, crowd = 11, first = { 'shield', 'tank', 'shield' }, enemies = { 'grunt', 'runner', 'pig', 'pig', 'rat', 'clinger', 'shield', 'shield', 'tank' } }
		},
		sky = { 0.64, 0.72, 0.83 },
		hills = { { 0.52, 0.61, 0.73 }, { 0.41, 0.50, 0.62 } }
	},
	{
		finish = 4200,
		arsenal = { 'claws', 'hammer' },
		waves =
		{
			{ ends = 1650, delay = 3.2, crowd = 7, first = { 'rat', 'rat', 'grunt' }, enemies = { 'grunt', 'runner', 'rat', 'rat', 'clinger' } },
			{ ends = 3150, delay = 2.9, crowd = 8, first = { 'tank', 'pig' }, enemies = { 'runner', 'pig', 'rat', 'rat', 'clinger', 'shield' } },
			{ ends = 4200, delay = 7, crowd = 4, boss = 'king', first = {}, enemies = { 'grunt', 'pig', 'clinger' } }
		},
		sky = { 0.78, 0.65, 0.42 },
		hills = { { 0.68, 0.54, 0.30 }, { 0.56, 0.45, 0.24 } }
	}
}

function level:choose(number)
	self.number = number
	for key, value in pairs(self.all[number]) do self[key] = value end
	self.length = self.finish + 800
end

level:choose(1)

function level:isLast()
	return self.number == #self.all
end

function level:start()
	-- nothing attacks until the cat first rides the turtle
	self.started = false
	self.bossBeaten = false
	self:startWave(1)
end

function level:startWave(number)
	self.wave = number
	self.waveTime = 0
	self.spawnTime = 1
	self.spawned = 0
	local boss = self.waves[number].boss
	self.boss = boss and Enemy.spawn(boss)
end

-- nobody fights on without their king. the level is over in a moment
function level:beatBoss()
	self.bossBeaten = true
	for _, enemy in ipairs(Enemy.all()) do enemy:die() end
	game.timer.add(BOSS_DEATH_TIME, function() game:finish('won') end)
end

function level:update(dt)
	self.started = self.started or game.turtle.forces[WALK] ~= nil
	if self.endless then return end

	local x = game.turtle.shape:center()

	if self.bossBeaten then return end
	if self.boss and self.boss.dead then return self:beatBoss() end

	if x >= self.finish and not self.boss then
		game:finish('won')
		return
	end

	if not self.started then return end

	self.waveTime = self.waveTime + dt
	if x >= self.waves[self.wave].ends and not self.boss then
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
		love.graphics.printf(self.waves[i + 1].boss and 'Boss' or 'Wave ' .. i + 1, x - 32, ground - 74, 64, 'center')
	end

	-- the finish line. nobody gets to it when there's a boss
	if self.waves[#self.waves].boss then return end
	for row = 0, 17 do
		for column = 0, 1 do
			local shade = (row + column) % 2 == 0 and 1 or 0.1
			love.graphics.setColor(shade, shade, shade)
			love.graphics.rectangle('fill', self.finish + column * 10, ground - 180 + row * 10, 10, 10)
		end
	end

	love.graphics.setColor(1, 1, 1)
end
