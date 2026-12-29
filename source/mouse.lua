mouse = {}
mouse.keys = {}
-- LOVE numbers the buttons: 1 is left, 2 is right
mouse.keys[1] = {}
mouse.keys[2] = {}

local function attack()
	if not game:acceptsInput() then return end
	game.cat:attack()
end

local function afterAttack()
	if not game.cat then return end
	game.cat:afterAttack()
end

mouse.keys[1].pressed	= attack
mouse.keys[1].released	= afterAttack

function mouse:press(key)
	if menu:isOpen() then
		if key == 1 then menu:click() end
		return
	end
	if key == 1 and spawner:click() then return end

	local key = mouse.keys[key]
	if key ~= nil and key.pressed ~= nil then key.pressed() end
end

function mouse:release(key)
	local key = mouse.keys[key]
	if key ~= nil and key.released ~= nil then key.released() end
end

function mouse:releaseAll()
	afterAttack()
end

-- where the player is pointing at on the screen
function mouse.getPosition()
	return gamepad:pointer() or (vector.new(love.mouse.getPosition()) - canvas.offset) / canvas.scale
end

function mouse.isOver(x, y, width, height)
	local position = mouse.getPosition()
	return position.x >= x and position.x < x + width and position.y >= y and position.y < y + height
end
