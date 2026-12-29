-- what the turtle looks like. x goes from its center to the front, y from the ground up
turtleBody = {}

-- half of the shell's width, its height, and where it ends above the legs
local HALF_WIDTH, HEIGHT, RIM = 100, 100, 24
-- half of the flat part on top
local TOP = 62
turtleBody.halfWidth, turtleBody.height, turtleBody.rim, turtleBody.top = HALF_WIDTH, HEIGHT, RIM, TOP

-- the front half of the turtle, from the top down. the back is the same.
-- what's drawn is also what the cat stands on, what everybody bumps into and what stops the bullets
local side = { { TOP, HEIGHT }, { 76, 92 }, { HALF_WIDTH, RIM }, { HALF_WIDTH, 0 } }

-- all the way around, clockwise from the top
turtleBody.outline = {}
for i = 1, #side do turtleBody.outline[i] = vector.new(side[i][1], side[i][2]) end
for i = #side, 1, -1 do table.insert(turtleBody.outline, vector.new(-side[i][1], side[i][2])) end

-- how far the turtle gets with one step of a leg
local STRIDE = 48

local SKIN, DARK_SKIN = { 0.70, 0.70, 0.38 }, { 0.50, 0.51, 0.27 }
local OUTLINE = { 0.11, 0.14, 0.05 }

-- how high the shell is at x
function turtleBody.heightAt(x)
	x = math.min(math.abs(x), HALF_WIDTH)
	if x <= TOP then return HEIGHT end

	for i = 2, #side do
		local upper, lower = side[i - 1], side[i]
		if x <= lower[1] then
			return upper[2] + (lower[2] - upper[2]) * (x - upper[1]) / (lower[1] - upper[1])
		end
	end
end

-- how far from the center the side of the shell is at that height
function turtleBody.widthAt(height)
	-- somebody might be pushed into the ground for a moment
	height = math.clamp(height, 0, HEIGHT)
	for i = 2, #side do
		local upper, lower = side[i - 1], side[i]
		if height >= lower[2] then
			return upper[1] + (lower[1] - upper[1]) * (upper[2] - height) / (upper[2] - lower[2])
		end
	end
end

-- adds points along the shell, on a line that goes from one fraction of its height to another
local function addCurve(points, fromX, toX, fromPart, toPart)
	for i = 0, 10 do
		local x = fromX + (toX - fromX) * i / 10
		points[#points + 1] = x
		points[#points + 1] = RIM + (turtleBody.heightAt(x) - RIM) * (fromPart + (toPart - fromPart) * i / 10)
	end
end

local function shrink(points, factor)
	local x, y = 0, 0
	for i = 1, #points, 2 do x, y = x + points[i] * 2 / #points, y + points[i + 1] * 2 / #points end

	local smaller = {}
	for i = 1, #points, 2 do
		smaller[i], smaller[i + 1] = x + (points[i] - x) * factor, y + (points[i + 1] - y) * factor
	end
	return smaller
end

-- without the legs
local shell = {}
for _, point in ipairs(turtleBody.outline) do
	if point.y > 0 then
		shell[#shell + 1] = point.x
		shell[#shell + 1] = point.y
	end
end

-- the plates of the shell: three on top, and four below them which reach up in between
local plates = {}
for center = -62, 62, 62 do
	local plate, left, right = {}, center - 31, center + 31
	addCurve(plate, left, right, 1, 1)
	addCurve(plate, right, center, 0.60, 0.44)
	addCurve(plate, center, left, 0.44, 0.60)
	plates[#plates + 1] = plate
end
for center = -93, 93, 62 do
	local plate = {}
	local left, right = math.max(center - 31, -98), math.min(center + 31, 98)
	local peak = math.clamp(center, left, right)
	addCurve(plate, left, peak, center < -90 and 0.55 or 0.44, 0.60)
	addCurve(plate, peak, right, 0.60, center > 90 and 0.55 or 0.44)
	addCurve(plate, right, left, 0.12, 0.12)
	plates[#plates + 1] = plate
end

-- x: where the leg is. phase: when it takes its step. a foot on the ground stays where it is
local function drawLeg(x, phase, walked, color)
	local step = (walked / STRIDE + phase) % 1
	local forward, lift
	if step < 0.5 then
		forward, lift = STRIDE / 4 - STRIDE * step, 0
	else
		forward, lift = -STRIDE / 4 + STRIDE * (step - 0.5), 8 * math.sin((step - 0.5) * 2 * math.pi)
	end

	local foot = x + forward
	-- the bigger, dark one below is the outline
	for _, layer in ipairs({ { 2, OUTLINE }, { 0, color } }) do
		local edge = layer[1]
		love.graphics.setColor(layer[2])
		love.graphics.polygon('fill', x - 15 - edge, RIM + 10, x + 15 + edge, RIM + 10,
			foot + 12 + edge, lift + 5, foot - 12 - edge, lift + 5)
		love.graphics.rectangle('fill', foot - 13 - edge, lift, 29 + 2 * edge, 9 + edge, 4)
	end
end

-- where the head comes out of the shell
local function drawOpening()
	love.graphics.setColor(OUTLINE)
	love.graphics.polygon('fill', 74, RIM, 76, RIM + 17, 82, RIM + 24, 89, RIM + 24, HALF_WIDTH, RIM)
end

-- out: 0 is all the way in the shell, where only its eyes show. 1 is all the way out, and more stretches its neck
local function drawHead(out, blinking)
	local x, y = 83 + 35 * out, 36 + 6 * out
	local width, height = 8 + 8 * out, 8 + 4 * out

	for _, layer in ipairs({ { 2 * out, OUTLINE }, { 0, SKIN } }) do
		local edge = layer[1]
		love.graphics.setColor(layer[2])
		love.graphics.setLineWidth(8 + 9 * out + 2 * edge)
		love.graphics.line(80, RIM + 7, x, y - 2)
		love.graphics.ellipse('fill', x, y, width + edge, height + edge)
	end
	-- it's dark in there
	love.graphics.setColor(OUTLINE[1], OUTLINE[2], OUTLINE[3], 0.7 * math.max(1 - out, 0))
	love.graphics.ellipse('fill', x, y, width, height)

	love.graphics.setColor(OUTLINE)
	love.graphics.setLineWidth(1.5)
	if out > 0.5 then love.graphics.line(x + 14, y - 4, x + 8, y - 6, x + 2, y - 4) end
	if blinking then
		love.graphics.line(x + 1, y + 4, x + 8, y + 4)
	else
		love.graphics.setColor(1, 1, 1)
		love.graphics.circle('fill', x + 5, y + 4, 4.5)
		love.graphics.setColor(OUTLINE)
		love.graphics.circle('fill', x + 6.5, y + 4, 2.5)
	end
end

local function drawPlates()
	love.graphics.setColor(OUTLINE)
	love.graphics.polygon('fill', shell)
	for _, plate in ipairs(plates) do
		love.graphics.setColor(0.33, 0.48, 0.06)
		love.graphics.polygon('fill', shrink(plate, 0.93))
		love.graphics.setColor(0.46, 0.65, 0.08)
		love.graphics.polygon('fill', shrink(plate, 0.72))
		love.graphics.setColor(0.60, 0.80, 0.18)
		love.graphics.polygon('fill', shrink(plate, 0.42))
	end

	-- the outer plates cover its edge
	love.graphics.setColor(OUTLINE)
	love.graphics.setLineWidth(2.5)
	love.graphics.line(shell)
end

local function drawRim()
	love.graphics.setColor(OUTLINE)
	love.graphics.rectangle('fill', -HALF_WIDTH - 2, RIM - 6, 2 * HALF_WIDTH + 4, 15, 7)
	love.graphics.setColor(0.62, 0.60, 0.22)
	love.graphics.rectangle('fill', -HALF_WIDTH, RIM - 4, 2 * HALF_WIDTH, 11, 5)
	love.graphics.setColor(OUTLINE)
	love.graphics.setLineWidth(1.5)
	for x = -75, 75, 25 do love.graphics.line(x, RIM - 4, x, RIM + 7) end
end

-- x, bottom: the middle of the turtle on the ground. walked: how far it got, which moves the legs.
-- headOut: how far its head is out of the shell, from 0 to 1. a bit more when it runs
function turtleBody.draw(x, bottom, walked, headOut, time)
	love.graphics.push()
	love.graphics.translate(math.floor(x), math.floor(bottom))
	love.graphics.scale(1, -1)

	-- the legs on the other side, and the tail
	drawLeg(-42, 0.5, walked, DARK_SKIN)
	drawLeg(62, 0, walked, DARK_SKIN)
	love.graphics.setColor(OUTLINE)
	love.graphics.polygon('fill', -90, RIM + 8, -90, RIM - 9, -119, RIM - 14)
	love.graphics.setColor(SKIN)
	love.graphics.polygon('fill', -92, RIM + 6, -92, RIM - 6, -114, RIM - 12)
	drawLeg(-66, 0, walked, SKIN)
	drawLeg(38, 0.5, walked, SKIN)

	drawPlates()
	drawOpening()
	drawHead(headOut, time % 4 < 0.15)
	drawRim()

	love.graphics.pop()
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end
