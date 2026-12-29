camera = {}
camera._x = 0
camera._y = 0
-- where it's drawn. nothing in the game depends on it
camera.viewX = 0
camera.viewY = 0
-- how strong the last shake was, and how long ago
camera.shakeStrength = 0
camera.shakeAge = 0
camera.scaleX = 1
camera.scaleY = 1
camera.rotation = 0

function camera:set()
  love.graphics.push()
  love.graphics.rotate(-self.rotation)
  love.graphics.scale(1 / self.scaleX, 1 / self.scaleY)
  love.graphics.translate(-self.viewX, -self.viewY)
end

function camera:unset()
  love.graphics.pop()
end

-- what the next frame shows. the turtle is drawn between two steps, and the camera stays with it
function camera:look()
	local x, y = 0, 0
	if game.turtle then x, y = game.turtle:drawOffset() end
	local shakeX, shakeY = self:shakeOffset()
	self.viewX = math.clamp(self._x + x, self._bounds.minx, self._bounds.maxx) + shakeX
	self.viewY = math.clamp(self._y + y, self._bounds.miny, self._bounds.maxy) + shakeY
end

function camera:update(dt)
	self.shakeAge = self.shakeAge + dt
end

-- a weak shake doesn't stop a stronger one
function camera:shake(strength)
	if strength > self:shakeLeft() then self.shakeStrength, self.shakeAge = strength, 0 end
end

function camera:shakeLeft()
	return self.shakeStrength * math.max(1 - self.shakeAge / SHAKE_TIME, 0)
end

-- mostly up and down, like whatever fell to the ground. in whole pixels like everything else
function camera:shakeOffset()
	local left = self:shakeLeft()
	return math.floor(0.5 * left * math.sin(self.shakeAge * 63) + 0.5), math.floor(left * math.cos(self.shakeAge * 80) + 0.5)
end

function camera:stopShaking()
	self.shakeStrength = 0
end

-- the camera is positioned 20% of the screen's width behind turtle's center
-- so that it follows turtle when he moves
function camera:positionCamera()
	if game.turtle then
		local turtleXCenter,turtleYCenter = game.turtle.shape:center()
		self:setPosition(
			math.floor(turtleXCenter - 0.2 * game:screenWidth()),
			math.floor(turtleYCenter - 0.5 * game:screenHeight()))
	end
end

function camera:setPosition(x, y)
	if x then self:setX(x) end
	if y then self:setY(y) end
end

function camera:setX(value)
	if self._bounds then
		self._x = math.clamp(value, self._bounds.minx, self._bounds.maxx)
	else
		self._x = value
	end
end

function camera:setY(value)
	if self._bounds then
		self._y = math.clamp(value, self._bounds.miny, self._bounds.maxy)
	else
		self._y = value
	end
end

function camera:move(dx, dy)
  self._x = self._x + (dx or 0)
  self._y = self._y + (dy or 0)
end

function camera:rotate(dr)
  self.rotation = self.rotation + dr
end

function camera:scale(sx, sy)
  sx = sx or 1
  self.scaleX = self.scaleX * sx
  self.scaleY = self.scaleY * (sy or sx)
end

function camera:setScale(sx, sy)
  self.scaleX = sx or self.scaleX
  self.scaleY = sy or self.scaleY
end

function camera:getBounds()
  return unpack(self._bounds)
end

function camera:setBounds(minx, miny, maxx, maxy)
  self._bounds = { minx = minx, miny = miny, maxx = maxx, maxy = maxy }
end