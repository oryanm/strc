scenery = {}

-- hills are rows of circles. the further away a row is the slower it moves
scenery.hills =
{
	{ speed = 0.15, spacing = 420, radius = 330, rise = 190, color = { 0.42, 0.57, 0.60 } },
	{ speed = 0.40, spacing = 300, radius = 260, rise = 95, color = { 0.33, 0.48, 0.47 } }
}

-- drawn behind the camera, in screen coordinates
function scenery:draw()
	local width, height = canvas.size:unpack()

	love.graphics.setColor(0.56, 0.71, 0.75)
	love.graphics.rectangle('fill', 0, 0, width, height)

	for _, hill in ipairs(self.hills) do
		love.graphics.setColor(hill.color)
		local x = -(camera._x * hill.speed) % hill.spacing - hill.spacing
		while x < width + hill.radius do
			love.graphics.circle('fill', x, height - hill.rise + hill.radius, hill.radius, 96)
			x = x + hill.spacing
		end
	end

	love.graphics.setColor(1, 1, 1)
end
