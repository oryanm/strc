-- shown whenever nobody is playing: before the game, while it's paused and after it ends
menu = {}
menu.selected = 1
-- how long a menu that opens by itself ignores the player, who is still busy fighting
menu.deafTime = 0.6
menu.deaf = 0

menu.top = 190
menu.itemWidth = 220
menu.itemHeight = 38

local function restart()
	game:reset()
	-- it might have been picked from the pause menu
	game:pause(false)
end

local function start(label)
	return { label = label, pick = restart }
end

local function chooseLevel(label, number)
	return { label = label, pick = function()
		level:choose(number or level.number + 1)
		restart()
	end }
end

local resume = { label = 'Resume', pick = function() game:pause(false) end }
local fullscreen =
{
	label = function() return love.window.getFullscreen() and 'Windowed' or 'Fullscreen' end,
	pick = function() game:toggleFullscreen() end
}
local debugLevel = { label = 'Debug level', pick = function()
	level.endless = true
	-- to try every weapon
	level:choose(#level.all)
	restart()
end }
local mainMenu = { label = 'Main menu', pick = function()
	game:stop()
	game:showTitle()
	game:pause(false)
end }
local quit = { label = 'Quit', pick = function() game:quit() end }

local function score()
	return string.format('%d:%02d, %d enemies killed, turtle at %d%%',
		math.floor(game.time / 60), math.floor(game.time % 60), game.kills,
		math.ceil(100 * game.turtle.health / game.turtle.maxHealth))
end

local screens =
{
	title = { title = 'Super Turtle Riding Cat', items = { debugLevel, fullscreen, quit } },
	paused = { title = 'Paused', items = { resume, start('Start over'), mainMenu, fullscreen, quit } },
	won = { title = 'Level clear!', items = { chooseLevel('Next level'), start('Play again'), mainMenu, quit }, text = score },
	wonLast = { title = 'You made it!', items = { start('Play again'), mainMenu, quit }, text = score },
	lost = { title = 'Game over', items = { start('Try again'), mainMenu, quit }, text = function()
		return string.format('You reached wave %d of %d', level.wave, #level.waves)
	end }
}

for number in ipairs(level.all) do
	table.insert(screens.title.items, number, chooseLevel('Level ' .. number, number))
end

function menu:load()
	self.font = love.graphics.newFont(20)
end

function menu:screen()
	if game.state == 'playing' then return game.paused and screens.paused or nil end
	if game.state == 'won' and level:isLast() then return screens.wonLast end
	return screens[game.state]
end

function menu:isOpen()
	return self:screen() ~= nil
end

-- start listening from the first item
function menu:open(deaf)
	self.selected = 1
	self.deaf = deaf or 0
end

function menu:update(dt)
	self.deaf = math.max(self.deaf - dt, 0)
end

function menu:move(step)
	self.selected = (self.selected - 1 + step) % #self:screen().items + 1
end

function menu:pick()
	self:screen().items[self.selected].pick()
end

local keys =
{
	up = function() menu:move(-1) end,
	down = function() menu:move(1) end,
	['return'] = function() menu:pick() end
}
keys.w, keys.s, keys.kpenter = keys.up, keys.down, keys['return']

-- returns whether the key was for the menu
function menu:press(key)
	if not self:isOpen() or not keys[key] then return false end
	if self.deaf == 0 then keys[key]() end
	return true
end

function menu:itemBounds(index)
	return (canvas.size.x - self.itemWidth) / 2, self.top + (index - 1) * (self.itemHeight + 8),
		self.itemWidth, self.itemHeight
end

-- select the item under the mouse. returns whether there is one
function menu:point()
	for index in ipairs(self:screen().items) do
		if mouse.isOver(self:itemBounds(index)) then
			self.selected = index
			return true
		end
	end

	return false
end

function menu:click()
	if self.deaf == 0 and self:point() then self:pick() end
end

-- drawn in screen coordinates
function menu:draw()
	local screen = self:screen()
	if not screen then return end

	love.graphics.setColor(0, 0, 0, 0.5)
	love.graphics.rectangle('fill', 0, 0, canvas.size:unpack())

	hud:drawTitle(screen.title, 1)
	if screen.text then hud:print(screen.text(), 0, 160, canvas.size.x, 'center') end

	love.graphics.setFont(self.font)
	for index, item in ipairs(screen.items) do
		local x, y, width, height = self:itemBounds(index)
		if index == self.selected then
			love.graphics.setColor(0.35, 0.55, 0.05)
		else
			love.graphics.setColor(0, 0, 0, 0.45)
		end
		love.graphics.rectangle('fill', x, y, width, height, 6)
		hud:print(type(item.label) == 'function' and item.label() or item.label, x, y + 7, width, 'center')
	end
	love.graphics.setFont(hud.font)

	love.graphics.setColor(1, 1, 1)
end
