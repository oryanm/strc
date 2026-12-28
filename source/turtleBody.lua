-- what the turtle looks like. x goes from its center to the front, y from the ground up.
-- the head fills the front corner of its box, which is what stops the cat from shooting any lower
turtleBody = {}

local HALF_WIDTH, HEIGHT = 100, 100
-- where the shell ends above the legs, and how round it is: 2 is an ellipse, more is closer to a box
local RIM, ROUNDNESS = 24, 2.5
-- how far the turtle gets with one step of a leg
local STRIDE = 48

local SKIN, DARK_SKIN = { 0.70, 0.70, 0.38 }, { 0.50, 0.51, 0.27 }
local OUTLINE = { 0.11, 0.14, 0.05 }

local function shellHeight(x)
	local height = (1 - math.min(math.abs(x) / HALF_WIDTH, 1) ^ ROUNDNESS) ^ (1 / ROUNDNESS)
	return RIM + (HEIGHT - RIM) * height
end

-- adds points along the shell, on a line that goes from one fraction of its height to another
local function addCurve(points, fromX, toX, fromPart, toPart)
	for i = 0, 6 do
		local x = fromX + (toX - fromX) * i / 6
		points[#points + 1] = x
		points[#points + 1] = RIM + (shellHeight(x) - RIM) * (fromPart + (toPart - fromPart) * i / 6)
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

local shell = {}
addCurve(shell, -HALF_WIDTH, 0, 1, 1)
addCurve(shell, 0, HALF_WIDTH, 1, 1)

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

local function drawNeck()
	love.graphics.setLineJoin('bevel')
	for _, stroke in ipairs({ { 25, OUTLINE }, { 21, SKIN } }) do
		love.graphics.setColor(stroke[2])
		love.graphics.setLineWidth(stroke[1])
		love.graphics.line(80, RIM, 87, 42, 93, 60, 97, 82)
	end
end

local function drawHead(blinking)
	love.graphics.setColor(OUTLINE)
	love.graphics.ellipse('fill', 102, 86, 19, 15)
	love.graphics.setColor(SKIN)
	love.graphics.ellipse('fill', 102, 86, 17, 13)

	love.graphics.setColor(OUTLINE)
	love.graphics.setLineWidth(1.5)
	love.graphics.line(118, 82, 111, 79, 104, 81)
	if blinking then
		love.graphics.line(103, 90, 110, 90)
	else
		love.graphics.setColor(1, 1, 1)
		love.graphics.circle('fill', 107, 90, 4.5)
		love.graphics.setColor(OUTLINE)
		love.graphics.circle('fill', 108.5, 90, 2.5)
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

-- left, bottom: the corner of the turtle's box on the ground
function turtleBody.draw(left, bottom, walked, time)
	love.graphics.push()
	love.graphics.translate(math.floor(left) + HALF_WIDTH, math.floor(bottom))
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

	-- the neck comes out from between the rim and the shell
	drawPlates()
	drawNeck()
	drawRim()
	drawHead(time % 4 < 0.15)

	love.graphics.pop()
	love.graphics.setLineWidth(1)
	love.graphics.setColor(1, 1, 1)
end
