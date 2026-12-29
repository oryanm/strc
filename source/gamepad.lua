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
local PRESS, LET_GO = 0.5, 0.3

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
		hold(axis, nil)
		if math.abs(value) > PRESS and (menu:isOpen() or not keys.onlyInMenu) then hold(axis, key) end
	end
end

function gamepad:remove(joystick)
	if joystick ~= self.joystick then return end
	for input in pairs(held) do hold(input, nil) end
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
