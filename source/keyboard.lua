keyboard = {}
keyboard.keys = {}
keyboard.keys.right		= {}
keyboard.keys.left 		= {}
keyboard.keys.up 			= {}
keyboard.keys.space 		= {}
keyboard.keys.e 			= {}
keyboard.keys.p				= {}
keyboard.keys.w				= {}
keyboard.keys.a				= {}
keyboard.keys.s				= {}
keyboard.keys.d				= {}
keyboard.keys.r				= {}
keyboard.keys.q				= {}
keyboard.keys.f3			= {}
keyboard.keys.f11			= {}
keyboard.keys.escape 	= {}

local function moveRight()
	if not game:acceptsInput() then return end
	game.cat:moveRight()
end

local function moveLeft()
	if not game:acceptsInput() then return end
	game.cat:moveLeft()
end

local function jump()
	if not game:acceptsInput() then return end
	game.cat:jump()
end

local function afterMoveRight()
	if not game.cat then return end
	game.cat:afterMoveRight()
end

local function afterMoveLeft()
	if not game.cat then return end
	game.cat:afterMoveLeft()
end

local function afterJump()
	if not game.cat then return end
	game.cat:afterJump()
end

local function attack()
	if not game:acceptsInput() then return end
	game.cat:attack()
end

local function afterAttack()
	if not game.cat then return end
	game.cat:afterAttack()
end

local function toggleFullscreen()
	game:toggleFullscreen()
end

local function pauseGame()
	game:togglePause()
end

-- only when debugging: S is too close to the movement keys
local function spawnEnemy()
	if debugInfo.enabled and game:acceptsInput() then Enemy:new('grunt') end
end

local function toggleDebugInfo()
	debugInfo:toggle()
end

local function reload()
	if not game:acceptsInput() then return end
	game.cat:reload()
end

local function switchMelee()
	if not game:acceptsInput() then return end
	game.cat:switchMelee()
end

keyboard.keys.right.pressed		= moveRight
keyboard.keys.left.pressed 		= moveLeft
keyboard.keys.up.pressed 			= jump
keyboard.keys.space.pressed 		= jump
keyboard.keys.e.pressed 			= attack
keyboard.keys.p.pressed				= pauseGame
keyboard.keys.w.pressed				= jump
keyboard.keys.a.pressed				= moveLeft
keyboard.keys.s.pressed				= spawnEnemy
keyboard.keys.d.pressed				= moveRight
keyboard.keys.r.pressed				= reload
keyboard.keys.q.pressed				= switchMelee
keyboard.keys.f3.pressed			= toggleDebugInfo
keyboard.keys.escape.pressed 	= pauseGame

keyboard.keys.right.released	= afterMoveRight
keyboard.keys.left.released		= afterMoveLeft
keyboard.keys.up.released			= afterJump
keyboard.keys.space.released		= afterJump
keyboard.keys.e.released			= afterAttack
keyboard.keys.w.released			= afterJump
keyboard.keys.a.released			= afterMoveLeft
keyboard.keys.d.released			= afterMoveRight
keyboard.keys.f11.released		= toggleFullscreen

function keyboard:press(key)
	if menu:press(key) or spawner:press(key) then return end

	local key = keyboard.keys[key]
	if key == nil then return end
	key.held = true
	if key.pressed ~= nil then key.pressed() end
end

function keyboard:release(key)
	local key = keyboard.keys[key]
	if key == nil then return end
	key.held = false
	if key.released ~= nil then key.released() end
end

-- f11 acts when it's released, so only let go of the keys that move the cat
function keyboard:releaseAll()
	for _, name in ipairs({ 'right', 'left', 'd', 'a', 'up', 'w', 'space', 'e' }) do
		if keyboard.keys[name].held then keyboard:release(name) end
	end
end

-- keep running in the held direction after something interrupted the cat
function keyboard:resumeRunning()
	for _, name in ipairs({ 'right', 'left', 'd', 'a' }) do
		if keyboard.keys[name].held then keyboard.keys[name].pressed() end
	end
end
