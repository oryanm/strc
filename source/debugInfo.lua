debugInfo = {}
debugInfo.enabled = false

function debugInfo:toggle()
	self.enabled = not self.enabled
end

-- drawn through the camera, in level coordinates
function debugInfo:draw()
	if not self.enabled or not game.cat then return end
	local cat = game.cat
	local x1, y1, x2, y2 = cat.shape:bbox()

	love.graphics.setColor(1, 1, 1)
	cat:drawTrail()
	love.graphics.print(string.format("(%.1f, %.1f)", x2, y2), x2, y2)

	local force = cat:calculateAcceleration()
	love.graphics.print(table.concat(
	{
		"w : " .. game:screenWidth(),
		"h : " .. game:screenHeight(),
		string.format("p : (%06.2f, %06.2f)", x1, y1),
		"fps : " .. love.timer.getFPS(),
		string.format("v : (%07.3f, %07.3f)", cat.speed.x, cat.speed.y),
		string.format("f : (%012.3f, %012.3f)", force.x, force.y)
	}, "\n"), camera.viewX + 12, camera.viewY + 40)

	love.graphics.print("We choose to go to the moon. We choose to go to the moon in this decade and do the other things, not because they are easy, but because they are hard, because that goal will serve to organize and measure the best of our energies and skills, because that challenge is one that we are willing to accept, one we are unwilling to postpone, and one which we intend to win, and the others, too.", 100, 150)
end
