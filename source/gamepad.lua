gamepad = {}
gamepad.active = false
gamepad.aim = vector.new(1, 0)
gamepad.aimDistance = 240

local KEYS =
{
	a = 'space', x = 'e', y = 'r', b = 'q', rightshoulder = 'e', start = 'escape',
	dpleft = 'left', dpright = 'right', dpup = 'up', dpdown = 'down'
}
local MENU_KEYS = { a = 'return', b = 'escape' }

local AXES =
{
	leftx = { 'a', 'd' },
	lefty = { 'w', 's', onlyInMenu = true },
	triggerright = { nil, 'e' }
}
local AIM_AXES = { rightx = 'x', righty = 'y' }
local PRESS, LET_GO = 0.5, 0.3

local held = {}

local function isHeld(key)
	for _, heldKey in pairs(held) do
		if heldKey == key then return true end
	end
	return false
end

local function hold(input, key)
	local before = held[input]
	if before == key then return end
	held[input] = key
	if before and not isHeld(before) then keyboard:release(before) end
	if key then keyboard:press(key) end
end

function gamepad:letGo()
	for input in pairs(held) do hold(input, nil) end
end

function gamepad:use(joystick)
	if self.active and self.joystick == joystick then return end
	if self.joystick ~= joystick then
		self:letGo()
		self.stick = nil
	end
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

function gamepad:release(joystick, button)
	if joystick == self.joystick then hold(button, nil) end
end

function gamepad:move(joystick, axis, value)
	local keys = AXES[axis]
	if not keys and not AIM_AXES[axis] then return end
	local isIdle = keys and keys.onlyInMenu and not menu:isOpen()
	-- a stick is never quite still
	if math.abs(value) > LET_GO and not isIdle then self:use(joystick) end
	if joystick ~= self.joystick then return end

	if AIM_AXES[axis] then
		self.stick = self.stick or vector.new()
		self.stick[AIM_AXES[axis]] = value
		if self.stick:len() > PRESS then self.aim = self.stick:normalized() end
		return
	end

	local key = keys[value < 0 and 1 or 2]
	if math.abs(value) < LET_GO then
		hold(axis, nil)
	elseif held[axis] ~= key then
		hold(axis, nil)
		if math.abs(value) > PRESS and not isIdle then hold(axis, key) end
	end
end

function gamepad:remove(joystick)
	if joystick ~= self.joystick then return end
	self:letGo()
	if self.active and game.state == 'playing' then game:pause(true) end
	self:putAway()
	self.joystick = nil
end

function gamepad:pointer()
	if not self.active or not game.cat then return nil end
	return vector.new(game.cat.shape:center()) - vector.new(camera._x, camera._y) + self.aim * self.aimDistance
end

function gamepad:rumble(strength, time)
	if self.active then self.joystick:setVibration(strength, strength, time) end
end
