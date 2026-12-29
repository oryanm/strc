local step, x, heightOf = world.step, world.x, world.heightOf

local tests = {}
local function test(name, run) tests[#tests + 1] = { name = name, run = run } end

local function check(condition, ...)
	if not condition then error(string.format(...), 2) end
end

test('claws hurt a clinger on the shell at once', function()
	world.ride()
	local clinger = world.enemy('clinger', x(game.turtle) + 160)
	step(120)
	check(clinger.latched, 'the clinger should hold on to the shell')

	local cat = world.walk(300)
	clinger = world.enemy('clinger', x(game.turtle) + 160)
	step(60)
	cat:moveTo(x(game.turtle) + 145, game:groundLevel() - 34)
	cat:face(DIRECTION.LEFT)
	step(2)
	cat:attack()
	local steps = world.stepsUntil(30, function() return clinger.dead end)
	check(steps and steps <= 2, 'took %s steps', steps)
end)

test('claws hit whoever they touch once per swing', function()
	local cat = world.walk(300)
	local tank = world.dummy('tank', x(cat) + 60)
	local hits = world.recordHits(tank)
	cat:attack()
	step(30)
	check(#hits == 1, 'one swing hit %d times', #hits)
	cat:attack()
	step(30)
	check(#hits == 2, 'two swings hit %d times', #hits)
end)

test('claws reach a rat during a small hop', function()
	for hop = 0, 8, 2 do
		local cat = world.walk(300)
		local rat = world.dummy('rat', x(cat) + 38)
		cat.update = function() end
		cat:moveTo(x(cat), game:groundLevel() - 33.5 - hop)
		cat:attack()
		step(15)
		check(rat.dead, 'missed from %d px up', hop)
	end
end)

test('claws miss whoever is behind the cat', function()
	local cat = world.walk(300)
	local rat = world.dummy('rat', x(cat) - 38)
	cat:face(DIRECTION.RIGHT)
	cat:attack()
	step(15)
	check(not rat.dead, 'the rat is dead')
end)

test('a shield stops the claws in front and not from behind', function()
	for _, side in ipairs({ DIRECTION.LEFT, DIRECTION.RIGHT }) do
		local cat = world.walk(300)
		local carrier = world.dummy('shield', x(cat) + 45)
		carrier.direction = side
		cat:face(DIRECTION.RIGHT)
		cat:attack()
		step(15)
		check((carrier.health < 100) == (side == DIRECTION.RIGHT), 'facing %d it has %d health', side, carrier.health)
	end
end)

local HAMMER_LEVEL = 3

test('the cat has claws until the level with the hammer', function()
	for number, weapon in ipairs({ MeleeWeapon, MeleeWeapon, Hammer }) do
		local cat = world.walk(300, number)
		check(cat.weapon.class == weapon, 'in level %d it has a %s', number, cat.weapon.class.name)
	end
	check(world.walk(300, 1).weapon.class == MeleeWeapon, 'the hammer stays in the first level')
end)

test('a new weapon is added to the ones the cat has', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	check(#cat.arsenal == 2, 'it has %d weapons on foot', #cat.arsenal)
	for _, weapon in ipairs({ MeleeWeapon, Hammer, MeleeWeapon }) do
		keyboard:press('q')
		step()
		check(cat.weapon.class == weapon, 'it has a %s in its hands', cat.weapon.class.name)
	end
	local rat = world.dummy('rat', x(cat) + 38)
	cat:attack()
	step(2)
	check(rat.dead, 'the claws are as slow as the hammer')

	cat = world.walk(300, 1)
	keyboard:press('q')
	step()
	check(cat.weapon.class == MeleeWeapon, 'with only the claws it switches to a %s', cat.weapon.class.name)
end)

test('switching weapons waits for the end of the swing', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local tank = world.dummy('tank', x(cat) + 60)
	cat:attack()
	step(2)
	keyboard:press('q')
	step(30)
	check(tank.armour == 2, 'the hammer never came down')
	check(cat.weapon.class == Hammer, 'it switches before the hammer is up again')
	step(40)
	check(cat.weapon.class == MeleeWeapon, 'it never switches')
end)

test('the cat can switch weapons on the turtle, and keeps the gun until it gets off', function()
	local cat = world.ride(HAMMER_LEVEL)
	love.gamepadpressed(world.pad(), 'b')
	step()
	check(cat.weapon.class == Gun, 'the cat lost its gun')
	cat:moveRight()
	step(20)
	check(cat.weapon.class == MeleeWeapon, 'it gets off with a %s', cat.weapon.class.name)
	love.gamepadreleased(gamepad.joystick, 'b')
	love.mousemoved()
end)

test('a hammer takes a moment to come down, and hits everybody in reach once', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local tanks = { world.dummy('tank', x(cat) + 60), world.dummy('tank', x(cat) + 70) }
	local hits = { world.recordHits(tanks[1]), world.recordHits(tanks[2]) }
	cat:attack()
	step(math.floor(HAMMER_WINDUP / DELTA) - 1)
	check(#hits[1] == 0, 'it hits before it is down')
	step(30)
	check(#hits[1] == 1 and #hits[2] == 1, 'one swing hit %d and %d times', #hits[1], #hits[2])
end)

test('a hammer is slower than the claws', function()
	local swings = {}
	for number, name in pairs({ [1] = 'claws', [HAMMER_LEVEL] = 'hammer' }) do
		local cat = world.walk(300, number)
		local tank = world.dummy('tank', x(cat) + 60)
		tank.health = 10000
		local hits = world.recordHits(tank)
		for _ = 1, 240 do
			cat:attack()
			step()
		end
		swings[name] = #hits
	end
	check(swings.hammer * 2 <= swings.claws, 'it hits %d times while the claws hit %d times', swings.hammer, swings.claws)
	check(swings.hammer >= 3, 'it only hits %d times in 4 seconds', swings.hammer)
end)

test('a hammer reaches a rat on the ground, and misses whoever is behind the cat', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local front, back = world.dummy('rat', x(cat) + 70), world.dummy('rat', x(cat) - 40)
	cat:face(DIRECTION.RIGHT)
	cat:attack()
	step(40)
	check(front.dead and not back.dead, 'front dead: %s, back dead: %s', front.dead, back.dead)
end)

test('a hammer gets a clinger off the shell', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local clinger = world.enemy('clinger', x(game.turtle) + 160)
	step(60)
	check(clinger.latched, 'the clinger should hold on to the shell')
	cat:moveTo(x(game.turtle) + 145, game:groundLevel() - 34)
	cat:face(DIRECTION.LEFT)
	cat:attack()
	step(40)
	check(clinger.dead, 'the clinger is still there')
end)

test('a hammer breaks a shield from the front, and then bullets get through', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local carrier = world.dummy('shield', x(cat) + 45)
	cat:attack()
	step(40)
	check(not carrier.shielded, 'the shield is still there')
	check(carrier.health == 100, 'it has %d health, but the shield should have stopped the hit', carrier.health)

	carrier:moveTo(x(game.turtle) + 400, select(2, carrier.shape:center()))
	world.shoot(carrier.shape:center())
	step(60)
	check(carrier.health == 90, 'after a bullet it has %d health', carrier.health)
end)

test('a hammer from behind kills a shield carrier at once', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local carrier = world.dummy('shield', x(cat) + 45)
	carrier.direction = DIRECTION.RIGHT
	cat:attack()
	step(40)
	check(carrier.dead, 'it has %d health', carrier.health)
end)

test('a hammer always tears a plate off a tank, but only hurts it a lot while it is dizzy', function()
	for state, expected in pairs({ walk = 140, dizzy = 50 }) do
		local cat = world.walk(300, HAMMER_LEVEL)
		local tank = world.dummy('tank', x(cat) + 60)
		tank:enter(state)
		tank.damage, tank.knockback = 0, 0
		cat:attack()
		step(40)
		check(tank.armour == 2, 'a tank in %s has %d plates', state, tank.armour)
		check(tank.health == expected, 'a tank in %s has %d health', state, tank.health)
		check(tank.state == 'walk', 'the tank is %s', tank.state)
	end
end)

test('getting on the turtle puts the hammer away', function()
	local cat = world.walk(300, HAMMER_LEVEL)
	local struck = false
	for _, side in ipairs({ -1, 1 }) do
		local tank = world.dummy('tank', x(game.turtle) + side * 60)
		tank:moveTo(x(tank), game:groundLevel() - turtleBody.height - 34)
		tank.suffer = function(_, attacker) struck = struck or attacker == cat.melee end
	end
	cat:attack()
	step(2)
	cat:moveTo(x(game.turtle), game:groundLevel() - 140)
	step(60)
	check(cat.locked, 'the cat should be on the turtle')
	check(not struck, 'the hammer still came down')
	check(cat.melee.ready, 'the hammer is not ready for the next time')
end)

test('a swing ends when the cat gets back on the turtle', function()
	for number, windup in pairs({ [1] = 0, [HAMMER_LEVEL] = HAMMER_WINDUP }) do
		local cat = world.walk(300, number)
		cat:attack()
		step(math.ceil(windup / DELTA) + 2)
		check(cat.melee.attacking, 'the %s should be hitting', cat.melee.label)
		local struck = false
		for _, side in ipairs({ -1, 1 }) do
			local tank = world.dummy('tank', x(game.turtle) + side * 60)
			tank:moveTo(x(tank), game:groundLevel() - turtleBody.height - 34)
			tank.suffer = function(_, attacker) struck = struck or attacker == cat.melee end
		end
		cat:lock()
		cat:moveTo(x(game.turtle), game:groundLevel() - 140)
		check(not cat.melee.attacking, 'the %s goes on', cat.melee.label)
		step(20)
		check(not struck, 'the %s hits from the turtle', cat.melee.label)
	end
end)

local function meetKing(state, distance)
	local cat = world.walk(420)
	local king = world.enemy('king', x(cat) + (distance or 200))
	step(5)
	king:enter(state)
	return cat, king
end

test('the king leaps at a cat that stands still, and throws it', function()
	local cat, king = meetKing('crouch')
	local before = x(cat)
	check(world.stepsUntil(90, function() return cat.health < 100 end), 'the cat is unhurt')
	check(cat.health == 100 - KING_STATES.leap.damage, 'the cat has %d health', cat.health)
	check(cat.thrown, 'the cat was not thrown')
	step(20)
	check(king.state ~= 'dizzy', 'the king gets dizzy although it hit')
	check(math.abs(x(cat) - before) > 60, 'the cat only flew %.0f px', math.abs(x(cat) - before))
end)

test('a leap of the king hurts the cat once, and not when it takes off', function()
	local cat, king = meetKing('crouch', 80)
	local hits = world.recordHits(cat)
	world.stepsUntil(60, function() return king.state == 'leap' end)
	cat:moveTo(x(king), game:groundLevel() - 34)
	cat.safeTime = 0
	step(5)
	check(king.state == 'leap' and #hits == 0, 'the king hurts whoever is next to it when it takes off')
	for _ = 1, 40 do
		cat.safeTime = 0
		if king.state == 'leap' then step() end
	end
	check(#hits == 1, 'the leap hit the cat %d times', #hits)
end)

test('the king is dizzy after a leap that misses', function()
	for _, dodge in ipairs({ 'run', 'jump' }) do
		local cat, king = meetKing('crouch', 330)
		world.stepsUntil(60, function() return king.state == 'leap' end)
		if dodge == 'run' then
			cat:moveLeft()
		else
			cat:moveTo(x(cat) - 100, game:groundLevel() - 34)
			step(20)
			cat:jump()
		end
		world.stepsUntil(60, function() return king.state ~= 'leap' end)
		check(cat.health == 100, 'the %s did not help, the cat has %d health', dodge, cat.health)
		check(king.state == 'dizzy', 'after a %s the king is in %s', dodge, king.state)
		check(heightOf(king) < 1, 'the king is %.0f px up', heightOf(king))
	end
end)

test('the king leaps at the turtle when the cat rides, or hides behind it', function()
	for _, hides in ipairs({ false, true }) do
		local cat = hides and world.walk(-180) or world.ride()
		if hides then cat.takeHit = function() end end
		local king = world.enemy('king', x(game.turtle) + 400)
		step(5)
		king:enter('crouch')
		local hits = world.recordHits(game.turtle)
		world.stepsUntil(60, function() return king.state == 'leap' end)
		world.stepsUntil(60, function() return king.state ~= 'leap' end)
		step(10)
		check(#hits == 1 and hits[1] == KING_CRASH_DAMAGE, 'the landing hit the turtle %d times, first for %s', #hits, hits[1])
		check(king.state == 'walk', 'the king is in %s', king.state)
		check((king.shape:bbox()) - x(game.turtle) > turtleBody.halfWidth - 1, 'the king is in the shell')
	end
end)

test('the fur of the king stops most of a hit, unless it is dizzy', function()
	for state, expected in pairs({ walk = KING_FUR, dizzy = 1 }) do
		world.ride()
		local king = world.dummy('king', x(game.turtle) + 400)
		king:enter(state)
		king.damage = 0
		world.shoot(king.shape:center())
		step(60)
		local lost = king.maxHealth - king.health
		check(math.abs(lost - 10 * expected) < 0.01, 'in %s a bullet costs it %.1f', state, lost)
		check(not king:isFlashing(), 'it flickers while it gets shot')
	end
end)

test('the king calls rats, but not more and more of them', function()
	world.ride()
	local king = world.enemy('king', x(game.turtle) + 400)
	check(world.stepsUntil(1500, function() return #Enemy.all() > 1 end), 'the king never calls')

	for rats, calls in pairs({ [KING_ENOUGH_RATS - 1] = true, [KING_ENOUGH_RATS] = false }) do
		world.ride()
		king = world.enemy('king', x(game.turtle) + 400)
		for i = 1, rats do world.dummy('rat', x(game.turtle) + 250 + i * 10) end
		king.moves = 2
		world.stepsUntil(200, function() return king.state ~= 'walk' end)
		check((king.state == 'call') == calls, 'with %d rats around the king is in %s', rats, king.state)
	end
end)

test('the king stays on the screen, on the right side of the turtle', function()
	local cat = world.walk(300)
	local king = world.enemy('king', x(game.turtle) + 400)
	cat.takeHit = function() end
	for i = 1, 2400 do
		if i % 240 == 1 then cat:afterMoveLeft() cat:moveRight() elseif i % 240 == 121 then cat:afterMoveRight() cat:moveLeft() end
		if i % 50 == 0 then cat:jump() end
		step()
		local left, _, right = king.shape:bbox()
		check(left > x(game.turtle) + turtleBody.halfWidth - 2, 'the king is in the shell in %s', king.state)
		check(right < camera._x + game:screenWidth() + 1, 'the king leaves the screen in %s', king.state)
	end
end)

test('a level with a boss ends when the boss is dead, and not at the finish', function()
	local cat, king = world.boss(4)
	check(king.kind == ENEMIES.king and level.wave == #level.waves, 'there is no king')
	king.update = function() end
	king:moveTo(level.finish + 300, select(2, king.shape:center()))
	game.turtle:moveTo(level.finish + 10, select(2, game.turtle.shape:center()))
	step(10)
	check(game.state == 'playing', 'the turtle got past the boss, and the game is %s', game.state)

	Enemy.spawn('rat')
	king:enter('dizzy')
	king:takeHit(king.health)
	step(20)
	check(#Enemy.all() == 0, '%d enemies survive their king', #Enemy.all())
	check(game.state == 'playing', 'there is no time to see the king die')
	step(math.ceil(BOSS_DEATH_TIME / DELTA))
	check(game.state == 'won', 'the game is %s', game.state)
end)

test('the king blocks the turtle', function()
	local cat, king = world.boss(4)
	game.turtle:setHealth(1e6)
	step(1200)
	check(game.turtle:isBlocked(), 'nothing blocks the turtle')
	local before = x(game.turtle)
	step(300)
	check(x(game.turtle) - before < 40, 'the turtle walked %.0f px', x(game.turtle) - before)
end)

local function walkingSpeed()
	local before = x(game.turtle)
	step(60)
	return x(game.turtle) - before
end

test('the turtle gets fast when nobody touches it for a while', function()
	world.ride()
	step(30)
	local slow = walkingSpeed()
	world.rush()
	local fast = walkingSpeed()
	check(math.abs(fast / slow - RUN_SPEED) < 0.1, 'it walks %.0f and then %.0f px in a second', slow, fast)
end)

test('a fast turtle runs over whoever is small, and gets slower', function()
	for _, kind in ipairs({ 'grunt', 'runner' }) do
		world.rush()
		local enemy = world.enemy(kind, x(game.turtle) + 200)
		local hits = world.recordHits(game.turtle)
		check(world.stepsUntil(120, function() return enemy.dead end), 'the %s is still alive', kind)
		check(#hits == 0, 'the %s hurt the turtle', kind)
		check(game.turtle.pace < 1 and game.turtle.pace > 0, 'after a %s its pace is %.2f', kind, game.turtle.pace)
	end
end)

test('a slow turtle does not run over anybody', function()
	world.ride()
	local grunt = world.enemy('grunt', x(game.turtle) + 160)
	local hits = world.recordHits(game.turtle)
	step(120)
	check(not grunt.dead and #hits > 0, 'the grunt is gone')
end)

test('a pack of rats stops a fast turtle', function()
	world.rush()
	Enemy.spawn('rat', x(game.turtle) + 200)
	step(120)
	local left = #Enemy.all()
	check(left >= 3 and left <= 5, '%d of 8 rats are left', left)
	check(game.turtle.pace == 0, 'its pace is still %.2f', game.turtle.pace)
end)

test('whoever is not small makes a fast turtle slow at once', function()
	for _, kind in ipairs({ 'clinger', 'shield', 'tank', 'king', 'pig' }) do
		world.rush()
		local enemy = world.enemy(kind, x(game.turtle) + 260, 60)
		check(world.stepsUntil(400, function() return game.turtle.pace == 0 end), 'a %s does not stop it', kind)
		check(not enemy.dead or kind == 'pig', 'it ran over a %s', kind)
	end
end)

test('the turtle is slow again after the cat got off', function()
	local cat = world.rush()
	cat:moveRight()
	step(60)
	check(walkingSpeed() < 1, 'it runs on alone')
	cat:afterMoveRight()
	cat:moveTo(x(game.turtle), game:groundLevel() - 140)
	step(40)
	check(cat.locked and game.turtle.pace == 0, 'its pace is %.2f', game.turtle.pace)
end)

test('the cat stands still on a fast turtle', function()
	local cat = world.rush()
	local offset
	for _ = 1, 100 do
		world.frame(DELTA * 0.7)
		local now = math.floor(x(cat)) + cat:drawOffset() - math.floor(x(game.turtle)) - game.turtle:drawOffset()
		offset = offset or now
		check(math.abs(now - offset) <= 1 and math.abs(now) < 4, 'the cat is %d px off, and was %d', now, offset)
	end
end)

test('a bullet hurts as soon as it gets there', function()
	world.ride()
	local grunt = world.dummy('grunt', x(game.turtle) + 400)
	local bullet = world.shoot(grunt.shape:center())
	for _ = 1, 60 do
		step()
		local inside = game.objects[bullet.name] and grunt.shape:contains(bullet.shape:center())
		check(not inside or grunt.health < 50, 'it flies through the grunt without hurting it')
	end
	check(grunt.health == 40, 'the grunt has %d health', grunt.health)
end)

test('a bullet hurts only one enemy', function()
	world.ride()
	local grunts = {}
	for i = 1, 3 do grunts[i] = world.dummy('grunt', x(game.turtle) + 400) end
	world.shoot(grunts[1].shape:center())
	step(60)
	local hurt = 0
	for _, grunt in ipairs(grunts) do if grunt.health < 50 then hurt = hurt + 1 end end
	check(hurt == 1, 'it hurt %d', hurt)
end)

test('a bullet hits the nearest enemy on its way', function()
	world.ride()
	local far, near = world.dummy('rat', x(game.turtle) + 409, 0), world.dummy('rat', x(game.turtle) + 400, 0)
	world.shoot(x(far), select(2, far.shape:center()))
	step(60)
	check(near.dead and not far.dead, 'near dead: %s, far dead: %s', near.dead, far.dead)
end)

test('no bullet passes through the corner of an enemy', function()
	for _, kind in ipairs({ 'rat', 'clinger' }) do
		world.ride()
		game.turtle.update = function() end
		local missed, shots = 0, 0
		for distance = 130, 680, 25 do
			for _, corner in ipairs({ { -0.45, -0.45 }, { 0.45, -0.45 }, { -0.45, 0.45 }, { 0.45, 0.45 } }) do
				local enemy = world.dummy(kind, x(game.turtle) + distance)
				enemy.health = 1000
				local enemyX, enemyY = enemy.shape:center()
				local target = vector.new(enemyX + corner[1] * enemy.kind.width, enemyY + corner[2] * enemy.kind.height)
				local muzzle = game.cat.weapons.long:muzzle()
				if not game.turtle:findHit(muzzle, target - muzzle) then
					shots = shots + 1
					local bullet = world.shoot(target:unpack())
					world.stepsUntil(62, function() return not game.objects[bullet.name] end)
					if enemy.health == 1000 then missed = missed + 1 end
				end
				enemy:destroy()
			end
		end
		check(shots > 50 and missed == 0, '%d of %d missed a %s', missed, shots, kind)
	end
end)

test('the shell and a shield stop bullets', function()
	world.ride()
	local rat = world.dummy('rat', x(game.turtle) + 112)
	world.shoot(rat.shape:center())
	local carrier = world.dummy('shield', x(game.turtle) + 400)
	world.shoot(carrier.shape:center())
	step(60)
	check(not rat.dead, 'the rat behind the shell is dead')
	check(carrier.health == 100, 'the shield carrier has %d health', carrier.health)
end)

test('everybody bites the turtle at a steady pace', function()
	local expected = { grunt = 18, runner = 19, rat = 6, shield = 18, tank = 16 }
	for kind, damage in pairs(expected) do
		world.ride()
		local enemy = world.enemy(kind, x(game.turtle) + 160)
		step(120)
		local hits, total = world.recordHits(game.turtle), 0
		for _ = 1, 1200 do
			step()
			enemy.health = enemy.maxHealth
		end
		for _, hit in ipairs(hits) do total = total + hit / 20 end
		check(math.abs(total - damage) <= damage * 0.15, 'a %s does %.1f damage per second instead of %d', kind, total, damage)
	end
end)

test('a bump never teleports anybody', function()
	local cat = world.walk(300)
	local grunt = world.enemy('grunt', x(cat) + 60)
	cat:moveRight()
	local catX, gruntX, furthest = x(cat), x(grunt), 0
	for _ = 1, 40 do
		step()
		furthest = math.max(furthest, math.abs(x(cat) - catX), math.abs(x(grunt) - gruntX))
		catX, gruntX = x(cat), x(grunt)
	end
	check(cat.health < 100, 'the grunt should have bitten the cat')
	check(furthest < 10, 'moved %.1f px in one step', furthest)
end)

test('running into an enemy does not lift it higher and higher', function()
	for _, kind in ipairs({ 'grunt', 'rat', 'runner' }) do
		local cat = world.walk(300)
		local enemy = world.enemy(kind, x(cat) + 60)
		local highest = 0
		enemy.health = 1000
		cat:moveRight()
		for _ = 1, 40 do
			step()
			highest = math.max(highest, heightOf(enemy))
		end
		check(highest < 30, 'the %s went %.0f px up', kind, highest)
	end
end)

test('walking into a rat is not landing on it', function()
	local cat = world.walk(300)
	world.dummy('rat', x(cat) + 60)
	cat:moveRight()
	local highest = 0
	for _ = 1, 30 do
		step()
		highest = math.max(highest, heightOf(cat))
	end
	check(highest < 1, 'the cat was lifted %.1f px', highest)
end)

test('the cat lands on the back of a tank', function()
	local cat = world.walk(300)
	local tank = world.dummy('tank', x(cat))
	cat:moveTo(x(tank) + 20, game:groundLevel() - 150)
	step(40)
	check(math.abs(heightOf(cat) - tank.kind.height) < 5, 'the cat is %.1f px up', heightOf(cat))
end)

test('nobody walks into the shell', function()
	for _, kind in ipairs({ 'grunt', 'runner', 'rat', 'shield', 'tank' }) do
		world.ride()
		local enemy = world.enemy(kind, x(game.turtle) + 200)
		for _ = 1, 400 do
			step()
			enemy.health = enemy.maxHealth
			local left = enemy.shape:bbox()
			local inside = x(game.turtle) + turtleBody.halfWidth - left
			check(inside < 1, 'a %s is %.1f px in the shell', kind, inside)
		end
	end
end)

test('the cat stays on the screen', function()
	for _, side in ipairs({ DIRECTION.LEFT, DIRECTION.RIGHT }) do
		local cat = world.walk(300)
		game.turtle:moveTo(1000, select(2, game.turtle.shape:center()))
		step()
		cat:moveTo(1000 + side * 150, game:groundLevel() - 34)
		cat[side == DIRECTION.LEFT and 'moveLeft' or 'moveRight'](cat)
		step(180)
		cat:afterMoveLeft()
		cat:afterMoveRight()
		step(30)
		game.turtle:moveTo(1000 - side * 30, select(2, game.turtle.shape:center()))
		step(300)
		local left, _, right = cat.shape:bbox()
		local outside = math.max(camera._x - left, right - camera._x - game:screenWidth())
		check(outside < 1, 'the cat is %.0f px outside', outside)
	end
end)

test('a restart doesn\'t drag the cat to where the camera was', function()
	world.ride()
	game.turtle:moveTo(3000, select(2, game.turtle.shape:center()))
	step(10)
	game:reset()
	local before = x(game.cat)
	step(10)
	check(math.abs(x(game.cat) - before) < 1, 'the cat moved %.0f px', x(game.cat) - before)
end)

test('the turtle stops when the cat gets off right after a landing', function()
	for wait = 0, 8 do
		local cat = world.ride()
		cat:jump()
		step(5)
		check(world.stepsUntil(60, function() return cat.jumpTime == 0 end), 'the cat never landed')
		step(wait)
		cat:moveRight()
		step(60)
		local before = x(game.turtle)
		step(60)
		check(not cat.locked, 'the cat is still on the turtle')
		check(x(game.turtle) - before < 1, '%d steps after landing: the turtle walked %.0f px alone', wait, x(game.turtle) - before)
	end
end)

test('a charging tank throws the cat and hurts it once', function()
	local cat = world.walk(400)
	local tank = world.enemy('tank', x(cat) + 150)
	local before = x(cat)
	local hits = world.recordHits(cat)
	check(world.stepsUntil(120, function() return cat.thrown end), 'the cat was never thrown')
	step(20)
	check(#hits >= 1 and cat.health == 80, 'the cat has %d health', cat.health)
	check(tank.state == 'proud', 'the tank is %s', tank.state)
	check(before - x(cat) > 100, 'the cat only flew %.0f px', before - x(cat))
end)

test('a charging tank hurts the turtle and gets dizzy', function()
	local cat = world.walk(300)
	local tank = world.dummy('tank', x(game.turtle) + 170)
	tank.update = nil
	tank:enter('charge')
	tank.direction = DIRECTION.LEFT
	tank.forces[WALK] = vector.new(-9000, 0)
	cat:moveTo(x(game.turtle) + 600, game:groundLevel() - 34)
	local hits = world.recordHits(game.turtle)
	step(20)
	check(tank.state == 'dizzy', 'the tank is %s', tank.state)
	check(#hits == 1 and hits[1] == 20, 'the turtle was hit %d times', #hits)
end)

test('a pig explodes on the turtle once', function()
	world.ride()
	world.enemy('pig', x(game.turtle) + 360, 100)
	local hits = world.recordHits(game.turtle)
	step(240)
	check(#hits == 1 and hits[1] == 100, 'the turtle was hit %d times', #hits)
end)

test('a pounce hurts and throws whoever is around', function()
	local cat = world.ride()
	local grunt = world.enemy('grunt', x(game.turtle) + 220)
	cat:moveRight()
	check(world.stepsUntil(90, function() return grunt.health < 50 end), 'the grunt is unhurt')
	check(cat.health == 100, 'the cat has %d health', cat.health)
	local before = x(grunt)
	step(20)
	check(x(grunt) > before, 'the grunt was not thrown away')
end)

test('a hurt cat is safe for a moment', function()
	local cat = world.walk(400)
	cat:takeHit(10)
	step(25)
	cat:takeHit(10)
	check(cat.health == 90, 'the cat has %d health', cat.health)
	step(10)
	cat:takeHit(10)
	check(cat.health == 80, 'the cat stays safe with %d health', cat.health)
end)

local function jumpLength()
	local cat = world.walk(300)
	cat:jump()
	step(3)
	return 3 + world.stepsUntil(90, function() return heightOf(cat) < 1 end)
end

local function highest(cat, steps)
	local height = 0
	for _ = 1, steps do
		step()
		height = math.max(height, heightOf(cat))
	end
	return height
end

test('a jump pressed just before landing still counts', function()
	local length = jumpLength()
	for early, jumps in pairs({ [1] = true, [3] = true, [5] = true, [15] = false }) do
		local cat = world.walk(300)
		cat:jump()
		step(length - early)
		cat:afterJump()
		cat:jump()
		step(early + 1)
		local height = highest(cat, 25)
		check((height > 80) == jumps, 'pressed %d steps early, the cat gets %.0f px high', early, height)
	end
end)

test('a tap just before landing is a small jump', function()
	local length = jumpLength()
	local cat = world.walk(300)
	cat:jump()
	step(length - 4)
	cat:afterJump()
	cat:jump()
	step()
	cat:afterJump()
	step(4)
	local height = highest(cat, 25)
	check(height > 80 and height < 110, 'the cat gets %.0f px high', height)
end)

test('the cat can jump just after it lost the ground, but not later', function()
	local function fall(late, jumps)
		local cat = world.walk(300)
		cat:moveTo(x(cat), game:groundLevel() - 434)
		step(late)
		if jumps then cat:jump() end
		step(8)
		return heightOf(cat)
	end
	check(fall(3, true) - fall(3, false) > 80, 'it can\'t jump after 3 steps')
	check(fall(15, true) == fall(15, false), 'it can still jump after 15 steps')
end)

test('the cat gets off when it lands with a direction pressed during the jump', function()
	for _, side in ipairs({ DIRECTION.LEFT, DIRECTION.RIGHT }) do
		local cat = world.ride()
		cat:jump()
		step(8)
		cat[side == DIRECTION.LEFT and 'moveLeft' or 'moveRight'](cat)
		check(cat.locked, 'the cat should come down on the turtle first')
		check(world.stepsUntil(60, function() return not cat.locked end), 'the cat is still on the turtle')
		check(cat.direction == side, 'the cat faces the wrong way')
		step(60)
		check((x(cat) - x(game.turtle)) * side > turtleBody.halfWidth, 'the cat is %.0f px from the turtle', x(cat) - x(game.turtle))
	end
end)

test('the cat stays on the turtle when the direction is let go before landing', function()
	local cat = world.ride()
	cat:jump()
	step(8)
	cat:moveRight()
	step(5)
	cat:afterMoveRight()
	step(90)
	check(cat.locked, 'the cat got off')
end)

test('the cat stays on the turtle after it jumped onto it', function()
	local cat = world.walk(160)
	cat:moveLeft()
	cat:jump()
	step(150)
	check(cat.locked, 'the cat is %.0f px from the turtle', x(cat) - x(game.turtle))
end)

test('the cat slows down in the air when nobody steers it', function()
	local cat = world.walk(300)
	cat:moveRight()
	step(20)
	cat:jump()
	step(10)
	cat:afterMoveRight()
	local before = x(cat)
	step(5)
	check(x(cat) - before > 15, 'the cat stops at once')
	world.stepsUntil(60, function() return heightOf(cat) < 1 end)
	check(x(cat) - before < 70, 'the cat drifts %.0f px', x(cat) - before)
end)

test('a hurt cat does not slow down in the air', function()
	local cat = world.walk(300)
	cat:moveTo(x(cat), game:groundLevel() - 200)
	step(1)
	cat.speed.x = 200
	cat:paralyze(HIT_PARALYZE_TIME)
	step(8)
	check(cat.airTime > 0 and cat.speed.x > 190, 'it slows down to %.0f', cat.speed.x)
end)

test('a jump in the middle of a fall or a bounce is as high as any other', function()
	for _, speed in ipairs({ -400, 400 }) do
		local cat = world.walk(300)
		cat:moveTo(x(cat), game:groundLevel() - 34 - 20)
		cat.airTime, cat.speed.y = DELTA, speed
		cat:jump()
		cat:afterJump()
		local top = 0
		for _ = 1, 40 do
			step()
			top = math.max(top, heightOf(cat) - 20)
		end
		check(math.abs(top - 93) < 4, 'with a speed of %d before it the jump is %.0f px high', speed, top)
	end
end)

test('a short press is enough to leap over the side of the shell', function()
	local cat = world.ride()
	cat:moveRight()
	step(4)
	cat:afterMoveRight()
	local start = x(game.turtle)
	step(60)
	check(x(cat) - start > 150, 'the cat only gets %.0f px far', x(cat) - start)
end)

test('landing on the turtle slides the cat to the middle', function()
	for distance = 130, 170, 8 do
		local cat = world.walk(distance)
		cat:moveLeft()
		cat:jump()
		local last, furthest, middle = x(cat), 0
		for i = 1, 60 do
			step()
			furthest = math.max(furthest, math.abs(x(cat) - last))
			last = x(cat)
			if cat.locked and not middle then
				middle = i
				check(cat.weapon == cat.weapons.long, 'the cat has no gun')
			end
			if middle and i >= middle + 8 then
				check(math.abs(x(cat) - x(game.turtle)) < 2, 'after 8 steps the cat is %.1f px off', x(cat) - x(game.turtle))
			end
		end
		check(middle, 'the cat never locked on')
		check(furthest < 10, 'the cat moved %.1f px in one step', furthest)
	end
end)

test('a jump falls faster than it rises and is as high as ever', function()
	for hold, expected in pairs({ [1] = 93, [30] = 162 }) do
		local cat = world.walk(300)
		cat:jump()
		local top, rise, fall = 0, 0, 0
		for i = 1, 60 do
			if i == hold + 1 then cat:afterJump() end
			step()
			if heightOf(cat) > top then
				top, rise = heightOf(cat), i
			elseif heightOf(cat) > 1 then
				fall = i - rise
			end
		end
		check(math.abs(top - expected) < 4, 'the jump is %.0f px high', top)
		check(fall < 0.8 * rise, 'it rises for %d steps and falls for %d', rise, fall)
	end
end)

test('nobody sinks into the floor or hops when they land', function()
	for height = 100, 130, 3 do
		for _, floor in ipairs({ 0, turtleBody.height }) do
			local cat = floor == 0 and world.walk(300) or world.ride()
			local grunt = world.dummy('grunt', x(game.turtle) + 500)
			grunt.update = nil
			grunt.forces[WALK] = nil
			cat:moveTo(x(cat), game:groundLevel() - 34 - floor - height)
			grunt:moveTo(x(grunt), game:groundLevel() - 10 - height)
			local landed = {}
			for _ = 1, 60 do
				step()
				for object, above in pairs({ [cat] = heightOf(cat) - floor, [grunt] = heightOf(grunt) }) do
					check(above > -1, 'the %s is %.1f px in the floor', object, -above)
					landed[object] = landed[object] or above < 0.5
					check(not landed[object] or above < 0.5, 'the %s hops %.1f px', object, above)
				end
			end
			check(landed[cat] and landed[grunt], 'somebody never landed')
		end
	end
end)

test('everybody is drawn between the steps', function()
	local cat = world.walk(300)
	cat:moveRight()
	step(20)
	world.frame(DELTA / 2)
	local last = x(cat) + cat:drawOffset()
	for _ = 1, 40 do
		world.frame(DELTA / 2)
		local drawn = x(cat) + cat:drawOffset()
		check(drawn - last >= 1 and drawn - last <= 4, 'the cat moves %.1f px in a frame', drawn - last)
		last = drawn
	end
end)

test('the camera is drawn as far as the turtle', function()
	world.ride()
	local left
	for _ = 1, 200 do
		world.frame(DELTA * 0.7)
		local offset = game.turtle:drawOffset()
		local onScreen = math.floor(x(game.turtle)) + offset - camera.viewX
		left = left or onScreen
		check(onScreen == left, 'the turtle shakes by %.1f px on the screen', onScreen - left)
	end
end)

test('nobody shakes when the game stands still', function()
	for _, state in ipairs({ 'lost', 'paused' }) do
		local cat = world.walk(300)
		cat:moveRight()
		step(20)
		world.frame(DELTA)
		if state == 'lost' then game.state = 'lost' else game.paused = true end
		world.frame(DELTA)
		local drawn = x(cat) + cat:drawOffset()
		for _ = 1, 20 do
			world.frame(DELTA * 0.7)
			check(x(cat) + cat:drawOffset() == drawn, 'the cat moves while the game is %s', state)
		end
		game.paused = false
		game.state = 'playing'
	end
end)

test('getting off the turtle is drawn as a slide', function()
	for _, jumps in ipairs({ false, true }) do
		for _, direction in ipairs({ 1, -1 }) do
			local cat = world.ride()
			step(10)
			world.frame(DELTA / 2)
			local function drawn() return math.floor((cat.shape:bbox())) + cat:drawOffset() end
			if jumps then cat:jump() step(6) end
			local last, off = drawn(), nil
			if direction == 1 then cat:moveRight() else cat:moveLeft() end
			for i = 1, 160 do
				local moved = (drawn() - last) * direction
				check(moved >= -1 and moved <= 9, 'the picture moves %d px in a frame', moved)
				last = drawn()
				if not cat.locked then off = off or i end
				if off and i == off + 20 then
					check(cat.slide == 0, 'the picture is still %.1f px behind', cat.slide)
					break
				end
				world.frame(DELTA / 2)
			end
			check(off, 'the cat never got off')
		end
	end
end)


test('the game freezes for a moment when the claws hit, once per swing', function()
	local cat = world.walk(300)
	world.dummy('tank', x(cat) + 60)
	world.dummy('tank', x(cat) + 66)
	cat:attack()
	local frozen = world.countFrozen(20)
	check(frozen == CLAW_FREEZE, 'it froze for %d steps', frozen)

	cat = world.walk(300)
	cat:attack()
	frozen = world.countFrozen(20)
	check(frozen == 0, 'missing froze it for %d steps', frozen)

	cat = world.walk(300, HAMMER_LEVEL)
	world.dummy('tank', x(cat) + 60)
	cat:attack()
	frozen = world.countFrozen(40)
	check(frozen == HAMMER_FREEZE, 'the hammer froze it for %d steps', frozen)
end)

test('the game freezes for a pounce that hits, and never for a bullet', function()
	for _, distance in ipairs({ 175, 700 }) do
		local cat = world.ride()
		world.dummy('grunt', x(game.turtle) + distance)
		cat:moveRight()
		local frozen = world.countFrozen(60)
		check(frozen == (distance == 175 and POUNCE_FREEZE or 0), 'from %d px it froze for %d steps', distance, frozen)
	end

	world.ride()
	local grunt = world.dummy('grunt', x(game.turtle) + 400)
	world.shoot(grunt.shape:center())
	local frozen = world.countFrozen(60)
	check(grunt.health < grunt.maxHealth and frozen == 0, 'a bullet froze it for %d steps', frozen)
end)

test('the camera shakes for a moment, but the game does not notice', function()
	local cat = world.ride()
	world.enemy('pig', x(game.turtle) + 60, 200).state = 'dive'
	local pig = Enemy.all()[1]
	pig:dive()
	local furthest, still = 0, 0
	for _ = 1, 120 do
		world.frame(DELTA)
		local shift = math.abs(camera.viewY - camera._y)
		furthest = math.max(furthest, shift)
		still = shift == 0 and still + 1 or 0
	end
	check(furthest >= 3 and furthest <= MAX_SHAKE, 'it shook by %.1f px', furthest)
	check(still > 40, 'it never stopped')
	check(camera._y == 0, 'the camera of the game moved')
end)

test('whoever is hurt flashes for a moment', function()
	local cat = world.walk(300)
	local grunt = world.dummy('grunt', x(cat) + 200)
	local tank = world.dummy('tank', x(cat) + 300)
	grunt:takeHit(1)
	tank:takeHit(1)
	cat:takeHit(1)
	game.turtle:takeHit(1)
	check(grunt:isFlashing() and cat:isFlashing(), 'somebody hurt does not flash')
	check(not tank:isFlashing(), 'the tank flashes, but its armour stopped the hit')
	check(not game.turtle:isFlashing(), 'the turtle flashes. it gets bitten all the time')
	step(8)
	check(not grunt:isFlashing() and not cat:isFlashing(), 'somebody still flashes')

	tank.armour = 0
	tank:takeHit(1)
	check(tank:isFlashing(), 'a tank without armour does not flash')
end)

test('the cat stretches when it jumps and squashes when it lands', function()
	local cat = world.walk(300)
	local left, top, right, bottom = cat.shape:bbox()
	check(cat.stretch == 1, 'the cat is stretched to %.2f while it stands', cat.stretch)
	cat:jump()
	step()
	check(cat.stretch > 1.1, 'the jump stretches it to %.2f', cat.stretch)
	local smallest = 1
	for _ = 1, 60 do
		step()
		smallest = math.min(smallest, cat.stretch)
		local x1, y1, x2, y2 = cat.shape:bbox()
		check(math.abs(x2 - x1 - right + left) < 0.01 and math.abs(y2 - y1 - bottom + top) < 0.01, 'its shape changed')
	end
	check(smallest < 0.85 and smallest > 0.6, 'the landing squashes it to %.2f', smallest)
	check(cat.stretch == 1, 'it stays stretched to %.2f', cat.stretch)
end)

test('riding the turtle does not squash the cat', function()
	local cat = world.ride()
	step(30)
	for _ = 1, 200 do
		step()
		check(cat.stretch == 1, 'the cat is stretched to %.2f', cat.stretch)
	end
end)

test('dust, sparks and bits come out where something happens', function()
	local cat
	local function burstsOf(run)
		return setmetatable(world.recordBursts(run), { __index = function() return 0 end })
	end

	cat = world.walk(300)
	check(burstsOf(function() step(60) end).dust == 0, 'standing makes dust')
	check(burstsOf(function() cat:jump() step(60) end).dust > 0, 'a jump makes no dust')

	cat = world.ride()
	check(burstsOf(function() world.shoot(x(game.turtle) + 90, game:groundLevel() - 20) step(30) end).sparks > 0,
		'a bullet makes no sparks on the shell')

	cat = world.walk(300)
	local rat = world.dummy('rat', x(cat) + 38)
	local bursts = burstsOf(function() cat:attack() step(10) end)
	check(rat.dead and bursts.sparks > 0 and bursts.bits > 0, 'claws that kill make %d sparks and %d bits', bursts.sparks, bursts.bits)
end)

test('a gamepad moves the cat and jumps like the keyboard', function()
	local cat, pad = world.walk(300), world.pad()
	love.gamepadaxis(pad, 'leftx', 0.2)
	check(not cat.forces[MOVE_RIGHT], 'a stick that is barely moved makes the cat run')
	love.gamepadaxis(pad, 'leftx', 0.9)
	check(cat.forces[MOVE_RIGHT], 'the stick does not make the cat run')
	love.gamepadaxis(pad, 'leftx', 0.4)
	check(cat.forces[MOVE_RIGHT], 'the cat stops while the stick is still pushed')
	love.gamepadaxis(pad, 'leftx', -0.9)
	check(cat.forces[MOVE_LEFT] and not cat.forces[MOVE_RIGHT], 'the cat does not turn around')
	love.gamepadaxis(pad, 'leftx', 0)
	check(not cat.forces[MOVE_LEFT], 'the cat runs on')

	love.gamepadpressed(pad, 'a')
	check(cat.forces[JUMP] and cat.holdingJump, 'the cat does not jump')
	love.gamepadaxis(pad, 'lefty', -0.9)
	love.gamepadaxis(pad, 'lefty', 0)
	check(cat.holdingJump, 'the stick ends the jump')
	love.gamepadreleased(pad, 'a')
	check(not cat.holdingJump, 'the jump goes on after the button')
end)

test('a gamepad aims and shoots, until the mouse moves', function()
	local cat, pad = world.ride(), world.pad()
	love.gamepadaxis(pad, 'rightx', 0)
	love.gamepadaxis(pad, 'righty', -1)
	local aim, center = gamepad:pointer(), vector.new(cat.shape:center())
	check(gamepad.active and math.abs(aim.x + camera._x - center.x) < 1 and aim.y < center.y - 100, 'it aims at %s', aim)
	love.gamepadaxis(pad, 'righty', 0)
	check(gamepad:pointer().y < center.y - 100, 'it forgets the aim when the stick is let go')

	love.gamepadaxis(pad, 'triggerright', 1)
	check(cat.weapon.attacking, 'the trigger does not shoot')
	love.gamepadaxis(pad, 'triggerright', 0)
	check(not cat.weapon.attacking, 'it shoots without the trigger')

	love.mousemoved()
	check(not gamepad.active, 'the mouse does not take over')
end)

test('a gamepad rumbles when the cat gets hurt or something heavy hits', function()
	local cat, pad = world.walk(300), world.pad()
	love.gamepadpressed(pad, 'y')
	cat:takeHit(10)
	check(pad.rumbled > 0, 'it does not rumble when the cat is hurt')

	world.ride()
	pad.rumbled = 0
	world.enemy('pig', x(game.turtle), 200):dive()
	step(40)
	check(pad.rumbled > 0, 'it does not rumble when a pig explodes')

	love.mousemoved()
	pad.rumbled = 0
	game:shake(8)
	check(pad.rumbled == 0, 'it rumbles while nobody uses it')
end)

test('a gamepad that is gone lets go of everything and pauses', function()
	local cat, pad = world.walk(300), world.pad()
	love.gamepadaxis(pad, 'leftx', 1)
	love.joystickremoved(pad)
	check(not cat.forces[MOVE_RIGHT] and game.paused and not gamepad.active, 'the game goes on without it')
	game.paused = false
end)

test('a second gamepad takes over from the first', function()
	local cat, first, second = world.walk(300), world.pad(), world.pad()
	love.gamepadaxis(first, 'leftx', 1)
	love.gamepadaxis(second, 'leftx', 0.1)
	check(cat.forces[MOVE_RIGHT], 'a gamepad nobody touches stops the cat')
	love.gamepadaxis(first, 'righty', -1)
	love.gamepadaxis(second, 'triggerleft', 1)
	love.gamepadaxis(second, 'lefty', 1)
	check(cat.forces[MOVE_RIGHT], 'an axis that does nothing stops the cat')
	love.gamepadaxis(second, 'rightx', 1)
	check(not cat.forces[MOVE_RIGHT], 'the cat runs on for the first one')
	check(gamepad.aim.y == 0, 'it still aims with the stick of the first one')
	love.gamepadpressed(second, 'a')
	love.gamepadreleased(first, 'a')
	check(cat.holdingJump, 'the first one ends the jump of the second')
	love.gamepadreleased(second, 'a')
	love.gamepadaxis(second, 'leftx', 1)
	love.gamepadaxis(first, 'leftx', 0)
	love.joystickremoved(first)
	check(cat.forces[MOVE_RIGHT] and not game.paused, 'the first one still stops the cat')
	love.joystickremoved(second)
	check(not cat.forces[MOVE_RIGHT] and game.paused, 'the game goes on without any')
	game.paused = false
end)

test('the trigger still shoots after the shoulder button is let go', function()
	local cat, pad = world.ride(), world.pad()
	love.gamepadpressed(pad, 'rightshoulder')
	love.gamepadaxis(pad, 'triggerright', 1)
	love.gamepadreleased(pad, 'rightshoulder')
	check(cat.weapon.triggered, 'the gun stops')
	love.gamepadaxis(pad, 'triggerright', 0)
	check(not cat.weapon.triggered, 'the gun goes on')
end)

test('a stick that is held during a pause still moves the cat', function()
	local cat, pad = world.walk(300), world.pad()
	love.gamepadaxis(pad, 'leftx', 0.8)
	for _ = 1, 2 do
		love.gamepadpressed(pad, 'start')
		love.gamepadreleased(pad, 'start')
	end
	check(not game.paused and cat.forces[MOVE_RIGHT], 'the cat ignores the stick')
	love.gamepadaxis(pad, 'leftx', 0)
	love.gamepadpressed(pad, 'start')
	love.gamepadreleased(pad, 'start')
	love.gamepadaxis(pad, 'leftx', 0.8)
	love.gamepadpressed(pad, 'start')
	love.gamepadreleased(pad, 'start')
	check(not game.paused and cat.forces[MOVE_RIGHT], 'the cat ignores a stick that was pushed during the pause')
	love.gamepadaxis(pad, 'leftx', 0)
	check(not cat.forces[MOVE_RIGHT], 'the cat runs on')
end)

test('a key that is held during a pause still moves the cat, but not off the turtle', function()
	local cat = world.walk(300)
	love.keypressed('d')
	love.keypressed('escape')
	love.keypressed('escape')
	check(cat.forces[MOVE_RIGHT], 'the cat ignores the key')
	love.keypressed('escape')
	love.keyreleased('d')
	love.keypressed('escape')
	check(not cat.forces[MOVE_RIGHT], 'the cat runs without the key')

	cat = world.ride()
	keyboard.keys.d.held = true
	game:pause(true)
	game:pause(false)
	keyboard.keys.d.held = false
	check(cat.locked, 'the cat got off')
end)

test('a pause in the middle of a jump does not keep the cat on the turtle', function()
	local cat = world.ride()
	cat:jump()
	cat:afterJump()
	step(8)
	love.keypressed('d')
	love.keypressed('escape')
	love.keypressed('escape')
	step(60)
	love.keyreleased('d')
	check(not cat.locked, 'the cat stays on the turtle')
end)

test('a cat that got hurt runs on while the key is held', function()
	local cat = world.walk(300)
	love.keypressed('d')
	cat:takeHit(10)
	check(not cat.forces[MOVE_RIGHT], 'the hit does not stop the cat')
	step(20)
	check(cat.forces[MOVE_RIGHT], 'the cat stands still')
	love.keyreleased('d')
end)

test('a click shoots at where the mouse is now, also behind the cat', function()
	local cat, aim = world.ride(), world.aim
	for _, side in ipairs({ -1, 1 }) do
		world.aim = vector.new(x(cat) - camera._x - side * 300, 300)
		step(2)
		world.aim = vector.new(x(cat) - camera._x + side * 300, 300)
		cat:attack()
		cat:afterAttack()
		local bullet
		for _, object in pairs(game.objects) do
			if object:isInstanceOf(Projectile) then bullet = object end
		end
		check(bullet and (x(bullet) - x(cat)) * side > 0, 'the bullet starts on the wrong side')
		bullet:destroy()
		step(10)
	end

	local new, wrong = Projectile.new, 0
	Projectile.new = function(...)
		local bullet = new(...)
		if (x(bullet) - x(cat)) * (world.aim.x + camera._x - x(cat)) < 0 then wrong = wrong + 1 end
		return bullet
	end
	cat:attack()
	for i = 1, 60 do
		world.aim = vector.new(x(cat) - camera._x + (i % 2 == 0 and 300 or -300), 300)
		step()
	end
	cat:afterAttack()
	Projectile.new = nil
	world.aim = aim
	check(wrong == 0, 'holding the trigger starts %d bullets on the wrong side', wrong)
end)

test('a quick click fires one bullet, and clicking is not faster than holding', function()
	local cat = world.ride()
	local gun = cat.weapons.long
	cat:attack()
	cat:afterAttack()
	step(10)
	check(gun.loadedAmmo == gun.clipSize - 1, 'a click fired %d bullets', gun.clipSize - gun.loadedAmmo)

	local function fired(clicks)
		gun.loadedAmmo = gun.clipSize
		for _ = 1, 60 do
			cat:attack()
			step()
			if clicks then cat:afterAttack() end
		end
		cat:afterAttack()
		step(10)
		return gun.clipSize - gun.loadedAmmo
	end
	local held, clicked = fired(false), fired(true)
	check(held >= 10 and clicked >= 10 and clicked <= held, 'holding fires %d bullets, clicking %d', held, clicked)
end)

test('the turtle stops and the gun is put away when the cat is pushed away in the air', function()
	local cat = world.ride()
	cat:attack()
	cat:jump()
	step(10)
	check(cat.locked and game.turtle.forces[WALK], 'the turtle should walk while the cat jumps on it')
	cat:moveTo(x(cat) + 200, select(2, cat.shape:center()))
	step(2)
	check(not cat.locked and not game.turtle.forces[WALK], 'the turtle walks on without the cat')
	check(cat.weapon == cat.melee and not cat.weapons.long.attacking, 'the cat keeps the gun')
end)

test('a gamepad picks from the menu', function()
	world.walk(300)
	local pad = world.pad()
	love.gamepadpressed(pad, 'start')
	check(game.paused, 'start does not pause')
	love.gamepadreleased(pad, 'start')
	love.gamepadaxis(pad, 'lefty', 1)
	love.gamepadaxis(pad, 'lefty', 0)
	check(menu.selected == 2, 'the stick selects item %d', menu.selected)
	love.gamepadpressed(pad, 'dpup')
	love.gamepadreleased(pad, 'dpup')
	love.gamepadpressed(pad, 'a')
	love.gamepadreleased(pad, 'a')
	check(not game.paused and game.cat.jumpTime == 0 and game.cat.jumpWanted <= 0, 'resuming does not work, or jumps')
end)

test('a cat that dies in the blast of the pig it touches ends the game', function()
	local cat = world.walk(300)
	level.endless = false
	cat.health = 5
	local pig = world.enemy('pig', x(cat), 20)
	pig.state, pig.course = 'dive', vector.new()
	step(2)
	check(pig.dead and cat.dead and game.state == 'lost', 'the game is %s', game.state)
end)

return tests
