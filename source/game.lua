game = {}
game.map = {}
game.map.width = -1
game.map.height = -1
game.objects = {}
game.paused = false
game.blend = 1
game.frozen = 0
game.state = 'stopped'
game.timer = require('lib.hump.timer')

game.collider = {}
game.earth = {}
game.turtle = {}
game.cat = {}


function game:start()
	self.time = 0
	self.frozen = 0
	self.kills = 0
	self:setMapBounds()
	self:setCameraBounds()

	self.collider = HardonCollider.new(100, on_collide, done_collide)
	self.earth = Earth:new()
	self.turtle = Turtle:new()
	self.cat = Cat:new()
	effects:clear()
	camera:stopShaking()
	camera:positionCamera()
	camera:look()

	level:start()
	self.state = 'playing'
end

function game:showTitle()
	level.endless = false
	level:choose(1)
	self:start()
	self.state = 'title'
	menu:open()
end

function game:isRunning()
	return self.state == 'playing' or self.state == 'title'
end

function game:update(dt)
	for _, object in pairs(self.objects) do object:rememberPosition() end
	if not self:isRunning() then return end
	if self.frozen > 0 then
		self.frozen = self.frozen - 1
		return
	end
	self.time = self.time + dt

	-- update timers in the game, wherever they are
	self.timer.update(dt)
	local objects = {}
	for _, object in pairs(self.objects) do objects[#objects + 1] = object end
	for _, object in ipairs(objects) do
		if self.objects[object.name] == object then object:update(dt) end
		if not self:isRunning() then return end
	end

	self.contacts = {}
	self.collider:update(dt)
	self:strikeContacts()
	if not self:isRunning() then return end

	level:update(dt)
end

function game:freeze(steps)
	self.frozen = math.max(self.frozen, steps)
end

function game:shake(strength)
	camera:shake(strength)
	gamepad:rumble(strength / MAX_SHAKE, SHAKE_TIME)
end

-- let whoever touches each other hit each other. the collider calls in any order, so this waits until it's done.
-- otherwise the ground could stop somebody who was just thrown
function game:strikeContacts()
	for _, contact in ipairs(self.contacts) do
		local a, b = unpack(contact)
		if self:isRunning() and not (a.dead or b.dead) then b:strike(a) end
		if self:isRunning() and not (a.dead or b.dead) then a:strike(b) end
	end
end

function game:objectsByLayer()
	local objects = {}
	for _, object in pairs(self.objects) do objects[#objects + 1] = object end
	table.sort(objects, function(a, b)
		if a.layer ~= b.layer then return a.layer < b.layer end
		return a.name < b.name
	end)
	return objects
end

function game:finish(state)
	self.state = state
	menu:open(menu.deafTime)
end

function game:acceptsInput()
	return self.state == 'playing' and not self.paused
end


function game:togglePause()
	if self.state == 'playing' then self:pause(not self.paused) end
end

function game:pause(paused)
	self.paused = paused

	if self.paused then
		if self.state == 'playing' then menu:open() end
		gamepad:letGo()
		keyboard:releaseMovement()
		mouse:releaseAll()
		speakers.sound.pause('music')
	else
		speakers.sound.resume('music')
		keyboard:resumeRunning()
	end
end

function game:stop()
	for k,v in pairs(self.objects) do
		v:destroy()
	end

	self.collider:clear()
	self.timer.clear()
	self.state = 'stopped'
end

function game:reset()
	self:stop()
	self:start()
end

function game:quit()
	self:stop()
	love.event.push('quit')
end

function game:mapWidth()
	return self.map.width
end

function game:mapHeight()
	return self.map.height
end

function game:groundLevel()
	return self.map.height - 20
end

function game:screenWidth()
	return canvas.size.x * camera.scaleX
end

function game:screenHeight()
	return canvas.size.y * camera.scaleY
end

function game:setMapBounds()
	-- must be >= to screen width
	self.map.width = math.max(level.endless and math.huge or level.length, canvas.size.x)
	self.map.height = canvas.size.y
end

function game:setCameraBounds()
	-- the camera can move between 0 and the map's width minus the screen's width
	camera:setBounds(0, 0, self:mapWidth() - self:screenWidth(),
		self:mapHeight() - self:screenHeight())
end

function game:toggleFullscreen()
	love.window.setFullscreen(not love.window.getFullscreen(), "desktop")

	canvas:calculateScale()
end