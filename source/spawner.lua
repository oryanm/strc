-- the debug level's menu, which adds enemies while the game goes on.
-- number keys put them where the mouse is, clicking brings them in from the right like in a real wave
spawner = {}
spawner.top = 12
spawner.itemWidth = 100
spawner.itemHeight = 26

-- every kind of enemy, so new ones show up here by themselves
spawner.items = {}
for kind in pairs(ENEMIES) do
	spawner.items[#spawner.items + 1] = { label = kind, color = ENEMIES[kind].color, pick = function(x, altitude)
		Enemy.spawn(kind, x, altitude)
	end }
end
table.sort(spawner.items, function(a, b) return a.label < b.label end)
for key, item in ipairs(spawner.items) do item.key = key end

spawner.items[#spawner.items + 1] = { key = 0, label = 'clear', pick = function()
	for _, enemy in ipairs(Enemy.all()) do enemy:destroy() end
end }

function spawner:isOpen()
	return level.endless and game:acceptsInput()
end

-- returns whether the key was for the spawner
function spawner:press(key)
	if not self:isOpen() then return false end

	for _, item in ipairs(self.items) do
		if tostring(item.key) == key then
			item.pick(self:spotAtMouse())
			return true
		end
	end

	return false
end

-- returns whether the click was on the spawner
function spawner:click()
	if not self:isOpen() then return false end

	for index, item in ipairs(self.items) do
		if mouse.isOver(self:itemBounds(index)) then
			item.pick()
			return true
		end
	end

	return false
end

-- where the mouse is in the level, but never inside the turtle
function spawner:spotAtMouse()
	local position = mouse.getPosition()
	local x = position.x + camera._x
	local left, _, right = game.turtle.shape:bbox()
	if x > left - 60 and x < right then x = right + 10 end

	return x, math.max(game:groundLevel() - position.y - camera._y, 0)
end

function spawner:itemBounds(index)
	local step = self.itemWidth + 6
	return (canvas.size.x - #self.items * step + 6) / 2 + (index - 1) * step, self.top,
		self.itemWidth, self.itemHeight
end

-- drawn in screen coordinates
function spawner:draw()
	for index, item in ipairs(self.items) do
		local x, y, width, height = self:itemBounds(index)
		love.graphics.setColor(0, 0, 0, mouse.isOver(x, y, width, height) and 0.7 or 0.45)
		love.graphics.rectangle('fill', x, y, width, height, 6)
		if item.color then
			love.graphics.setColor(item.color)
			love.graphics.rectangle('fill', x + width - 20, y + 7, 12, 12, 3)
		end
		hud:print(item.key .. '  ' .. item.label, x + 10, y + 5, width, 'left')
	end

	hud:print(string.format('Keys: at the mouse. Click: from the right. Deaths: cat %d, turtle %d',
		game.cat.deaths, game.turtle.deaths), 0, self.top + self.itemHeight + 5, canvas.size.x, 'center')
end
