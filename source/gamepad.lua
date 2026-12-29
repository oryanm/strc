-- plays through the keyboard: every button stands for a key, so both do exactly the same.
-- only aiming is different, because there's no mouse
gamepad = {}
-- whether the player uses it. the mouse takes over when it moves
gamepad.active = false
-- where the right stick points, or pointed last
gamepad.aim = vector.new(1, 0)
gamepad.aimDistance = 240

local KEYS =
{
	a = 'space', x = 'e', y = 'r', b = 'q', rightshoulder = 'e', start = 'escape',
	dpleft = 'left', dpright = 'right', dpup = 'up', dpdown = 'down'
}
local MENU_KEYS = { a = 'return', b = 'escape' }

-- the keys for both ends of an axis
local AXES =
{
	leftx = { 'a', 'd' },
	lefty = { 'w', 's', onlyInMenu = true },
	triggerright = { nil, 'e' }
}
-- a stick has to go further to press a key than to let go of it, or it would flicker in between
local PRESS, LET_GO = 0.5, 0.3

-- the key that every button and axis holds down
local held = {}

local function hold(input, key)
	if held[input] == key then return end
	if held[input] then keyboard:release(held[input]) end
	held[input] = key
	if key then keyboard:press(key) end
end

function gamepad:use(joystick)
	if self.active and self.joystick == joystick then return end
	self.active, self.joystick = true, joystick
	love.mouse.setVisible(false)
end

function gamepad:putAway()
	if not self.active then return end
	self.active = false
	love.mouse.setVisible(true)
end

function gamepad:press(joystick, button)
	self:use(joystick)
	hold(button, menu:isOpen() and MENU_KEYS[button] or KEYS[button])
end

function gamepad:release(button)
	hold(button, nil)
end

function gamepad:move(joystick, axis, value)
	-- a stick is never quite still
	if math.abs(value) > LET_GO then self:use(joystick) end

	if axis == 'rightx' or axis == 'righty' then
		self.stick = self.stick or vector.new()
		self.stick[axis == 'rightx' and 'x' or 'y'] = value
		if self.stick:len() > PRESS then self.aim = self.stick:normalized() end
		return
	end

	local keys = AXES[axis]
	if not keys then return end
	local key = keys[value < 0 and 1 or 2]
	if math.abs(value) < LET_GO then
		hold(axis, nil)
	elseif held[axis] ~= key then
		-- it might have gone straight to the other side
		hold(axis, nil)
		if math.abs(value) > PRESS and (menu:isOpen() or not keys.onlyInMenu) then hold(axis, key) end
	end
end

-- it ran out of battery, or somebody pulled the plug
function gamepad:remove(joystick)
	if joystick ~= self.joystick then return end
	for input in pairs(held) do hold(input, nil) end
	if self.active and game.state == 'playing' then game:pause(true) end
	self:putAway()
	self.joystick = nil
end

-- where it aims on the screen, or nil if nobody uses it
function gamepad:pointer()
	if not self.active or not game.cat then return nil end
	return vector.new(game.cat.shape:center()) - vector.new(camera._x, camera._y) + self.aim * self.aimDistance
end

-- strength: from 0 to 1
function gamepad:rumble(strength, time)
	if self.active then self.joystick:setVibration(strength, strength, time) end
end
