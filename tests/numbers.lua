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

local function run(cat, direction)
	if direction == cat.runs then return end
	cat.runs = direction
	cat:afterMoveLeft()
	cat:afterMoveRight()
	if direction == 1 then cat:moveRight() elseif direction == -1 then cat:moveLeft() end
end

-- rides and shoots at whoever is nearest
local function shoot(cat)
	local nearest
	for _, enemy in ipairs(Enemy.all()) do
		if not nearest or x(enemy) < x(nearest) then nearest = enemy end
	end
	if not nearest then return cat:afterAttack() end
	world.aim = vector.new(nearest.shape:center()) - vector.new(camera._x, camera._y)
	if not cat.weapon.triggered then cat:attack() end
end

-- whoever is at the shell or close to it, where the gun doesn't help
local function findTrouble(range)
	local trouble
	for _, enemy in ipairs(Enemy.all()) do
		local distance = math.abs(x(enemy) - x(game.turtle))
		if heightOf(enemy) < 80 and enemy.kind ~= ENEMIES.pig and distance < range
			and (not trouble or distance < math.abs(x(trouble) - x(game.turtle))) then trouble = enemy end
	end
	return trouble
end

-- shoots, but jumps off to clear the shell, and gets back on when that's done or when it's hurt
local function clear(cat)
	if cat.paralyzed then cat.runs = nil return end
	cat:afterJump()
	if cat.locked then
		cat.runs = nil
		if not cat:canJump() then return end
		if findTrouble(150) or game.turtle:isBlocked() then run(cat, 1) else shoot(cat) end
		return
	end
	if cat.pouncing then return end

	local trouble = findTrouble(330)
	if not trouble or cat.health < 40 then
		run(cat, x(cat) > x(game.turtle) and -1 or 1)
		return cat:jump()
	end

	local distance = x(trouble) - x(cat)
	local side = distance > 0 and 1 or -1
	local state = trouble.state
	if state == 'aim' or state == 'charge' then
		-- over its back
		run(cat, state == 'charge' and side or 0)
		if state == 'charge' and math.abs(distance) < 170 then cat:jump() end
	else
		local near = math.abs(distance) < 30 + trouble.kind.width / 2
		run(cat, near and 0 or side)
		if near then
			cat:face(side)
			cat:attack()
		end
	end
end

-- how: 'clear' for somebody who jumps off to fight, or else it never does
function numbers.balance(number, seconds, how)
	local play = how == 'clear' and clear or shoot
	math.randomseed(1)
	local all = {}
	for try = 1, 6 do
		world.ride()
		game:stop()
		level.endless = false
		level:choose(tonumber(number))
		game:start()
		game.cat:moveTo(x(game.turtle), game:groundLevel() - 140)
		game.turtle:setHealth(1e6)
		local steps, fast = 0, 0

		for _ = 1, seconds * 60 do
			steps, fast = steps + 1, fast + game.turtle.pace
			play(game.cat)
			step()
			if game.state ~= 'playing' then break end
		end
		all[try] = string.format('%s after %d s: %.0f (%d kills, %.0f px, %.0f%% fast)', game.state, steps / 60,
			game.turtle and 1e6 - game.turtle.health or 0, game.kills, game.turtle and x(game.turtle) or 0, 100 * fast / steps)
	end
	show('level %d, damage to the turtle in %d seconds:\n    %s', number, seconds, table.concat(all, '\n    '))
end

-- shoots at the boss from the turtle and never jumps off
local function ride(cat, boss)
	world.aim = vector.new(boss.shape:center()) - vector.new(camera._x, camera._y + 20)
	if not cat.weapon.triggered then cat:attack() end
end

-- runs away from every leap, hits the boss while it's dizzy, and only gets on the turtle to heal
local function fight(cat, boss)
	if cat.paralyzed then cat.runs = nil return end
	local distance = x(boss) - x(cat)
	local side = distance > 0 and 1 or -1
	local left, right = x(game.turtle) + 130, camera._x + game:screenWidth() - 40
	cat:afterJump()

	if cat.locked then
		-- the boss has to come closer first
		if distance < 500 then cat.runs = nil run(cat, 1) else ride(cat, boss) end
	elseif boss.state == 'dizzy' then
		local near = math.abs(distance) < 100
		run(cat, not near and side or 0)
		cat:face(side)
		if near then cat:attack() end
	elseif boss.state == 'leap' then
		-- to where there's more room, and over the wave
		run(cat, right - x(cat) > x(cat) - left and 1 or -1)
		if boss.stateTime < 0.2 then cat:jump() end
	elseif cat.health < 50 then
		-- the turtle heals it
		run(cat, x(cat) > x(game.turtle) and -1 or 1)
		cat:jump()
	else
		-- in the open, behind the boss. over its back if it has to be
		local goal = math.min(x(boss) + 230, right)
		run(cat, math.abs(goal - x(cat)) > 15 and (goal > x(cat) and 1 or -1) or 0)
		if distance > 0 and distance < 170 then cat:jump() end
	end
end

-- how the fight against the boss of a level goes for somebody who rides, and for somebody who fights on foot
function numbers.boss(number)
	for name, play in pairs({ ['on the turtle'] = ride, ['on foot with claws'] = fight, ['on foot with a hammer'] = fight }) do
		local all = {}
		for try = 1, 6 do
			math.randomseed(try)
			local cat, boss = world.boss(tonumber(number))
			if name:find('claws') then cat:switchMelee() end
			local steps = world.stepsUntil(7200, function()
				if game.state == 'playing' and not boss.dead then play(cat, boss) end
				return game.state ~= 'playing' or boss.dead
			end)
			all[try] = string.format('%s after %.0f s (boss %.0f, turtle %.0f, cat %.0f)', boss.dead and 'won' or 'lost', (steps or 7200) / 60,
				math.max(boss.health, 0), game.turtle and game.turtle.health or 0, game.cat and game.cat.health or 0)
		end
		show('%s:\n    %s', name, table.concat(all, '\n    '))
	end
end

return numbers
