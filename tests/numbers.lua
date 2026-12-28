-- what the game feels like in numbers, to compare before and after a change
local step, x, heightOf = world.step, world.x, world.heightOf
local numbers = {}

local function show(...) print(string.format(...)) end

function numbers.numbers()
	for _, kind in ipairs({ 'grunt', 'runner', 'rat', 'shield', 'tank' }) do
		world.ride()
		local enemy = world.enemy(kind, x(game.turtle) + 160)
		step(120)
		local hits, total, furthest, fastest, last = world.recordHits(game.turtle), 0, 0, 0, x(enemy)
		for _ = 1, 1200 do
			step()
			enemy.health = enemy.maxHealth
			fastest, last = math.max(fastest, math.abs(x(enemy) - last)), x(enemy)
			furthest = math.max(furthest, last - x(game.turtle) - turtleBody.halfWidth - enemy.kind.width / 2)
		end
		for _, hit in ipairs(hits) do total = total + hit end
		show('%s at the shell: %.2f bites and %.1f damage per second, bounces %.0f px, at most %.1f px in a step', kind, #hits / 20, total / 20, furthest, fastest)
	end

	for _, kind in ipairs({ 'grunt', 'runner', 'rat', 'shield', 'tank' }) do
		local cat = world.walk(300)
		local enemy = world.enemy(kind, x(cat) + 50)
		enemy.health, enemy.damage, enemy.knockback, enemy.forces[WALK], enemy.armour = 1000, 0, 0, nil, 0
		if kind == 'tank' then enemy.stateTime, enemy.state = 100, 'proud' end
		if kind == 'shield' then enemy.direction = DIRECTION.RIGHT end
		local before = x(enemy)
		cat:attack()
		step(40)
		show('claws throw a %s %.0f px', kind, x(enemy) - before)
	end

	for _, kind in ipairs({ 'grunt', 'runner', 'tank' }) do
		world.ride()
		local enemy = world.enemy(kind, x(game.turtle) + 400)
		enemy.health, enemy.forces[WALK] = 1000, nil
		local before = x(enemy)
		world.shoot(enemy.shape:center())
		step(70)
		show('a bullet pushes a %s %.1f px', kind, x(enemy) - before)
	end

	for _, kind in ipairs({ 'grunt', 'rat', 'shield' }) do
		local cat = world.walk(400)
		local enemy = world.enemy(kind, x(cat) + 60)
		local before = x(cat)
		world.stepsUntil(100, function() return cat.health < 100 end)
		enemy.forces[WALK] = nil
		step(30)
		show('the bite of a %s throws the cat %.0f px', kind, before - x(cat))
	end

	for _, hold in ipairs({ 1, 30 }) do
		local cat = world.walk(300)
		cat:jump()
		local top, length = 0, 0
		for i = 1, 60 do
			if i == hold + 1 then cat:afterJump() end
			step()
			top = math.max(top, heightOf(cat))
			if heightOf(cat) > 1 then length = i end
		end
		show('jump held for %d steps: %.0f px high, %d steps long', hold, top, length)
	end

	for _, hold in ipairs({ 2, 60 }) do
		local cat = world.ride()
		cat:moveRight()
		local landed
		for i = 1, 60 do
			if i == hold + 1 then cat:afterMoveRight() end
			step()
			landed = landed or (not cat.pouncing and { x(cat) - x(game.turtle), i })
		end
		show('leaping off the turtle, direction held for %d steps: pounces %.0f px away after %d steps', hold, landed[1], landed[2])
	end

	do
		local cat = world.walk(300)
		local tank = world.enemy('tank', x(cat) + 150)
		world.stepsUntil(120, function() return cat.thrown end)
		local before = x(cat)
		step(60)
		show('a tank throws the cat %.0f px', before - x(cat))
	end

	world.ride()
	for i = 1, 10 do Enemy.spawn('rat', x(game.turtle) + 200 + i * 40) end
	step(30)
	local count, start = #Enemy.all(), love.timer.getTime()
	step(300)
	show('a step with %d enemies: %.2f ms of 16.7', count, (love.timer.getTime() - start) / 300 * 1000)
end

-- rides, shoots at whoever is nearest, and never jumps off
function numbers.balance(number, seconds)
	math.randomseed(1)
	local all = {}
	for run = 1, 6 do
		world.ride()
		game:stop()
		level.endless = false
		level:choose(tonumber(number))
		game:start()
		game.cat:moveTo(x(game.turtle), game:groundLevel() - 140)
		game.turtle:setHealth(1e6)

		for _ = 1, seconds * 60 do
			local nearest
			for _, enemy in ipairs(Enemy.all()) do
				if not nearest or x(enemy) < x(nearest) then nearest = enemy end
			end
			if nearest then
				world.aim = vector.new(nearest.shape:center()) - vector.new(camera._x, camera._y)
				if not game.cat.weapon.triggered then game.cat:attack() end
			else
				game.cat:afterAttack()
			end
			step()
			if game.state ~= 'playing' then break end
		end
		all[run] = string.format('%.0f (%d kills, %.0f px)', 1e6 - game.turtle.health, game.kills, x(game.turtle))
	end
	show('level %d, damage to the turtle in %d seconds: %s', number, seconds, table.concat(all, ', '))
end

return numbers
