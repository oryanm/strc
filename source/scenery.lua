scenery = {}

-- hills are rows of circles. the further away a row is the slower it moves
scenery.hills =
{
	{ speed = 0.15, spacing = 420, radius = 330, rise = 190 },
	{ speed = 0.40, spacing = 300, radius = 260, rise = 95 }
}

-- drawn behind the camera, in screen coordinates
function scenery:draw()
	local width, height = canvas.size:unpack()

	love.graphics.setColor(level.sky)
	love.graphics.rectangle('fill', 0, 0, width, height)

	for row, hill in ipairs(self.hills) do
		love.graphics.setColor(level.hills[row])
		local x = -(camera.viewX * hill.speed) % hill.spacing - hill.spacing
		while x < width + hill.radius do
			love.graphics.circle('fill', x, height - hill.rise + hill.radius, hill.radius, 96)
			x = x + hill.spacing
		end
	end

	love.graphics.setColor(1, 1, 1)
end
