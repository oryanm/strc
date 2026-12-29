canvas = {}
canvas.canvas = {}
canvas.size = vector.new(WIDTH, HEIGHT)
canvas.offset = vector.new()
canvas.scale = 0

function canvas:load()
	self.canvas = love.graphics.newCanvas(canvas.size.x, canvas.size.y)
	self.canvas:setFilter("nearest","nearest")
	-- keeps the shape of whatever is drawn, but in white
	self.white = love.graphics.newShader([[
		vec4 effect(vec4 color, Image image, vec2 spot, vec2 screen)
		{
			return vec4(1.0, 1.0, 1.0, color.a * Texel(image, spot).a);
		}
	]])
	self:calculateScale()
end

function canvas:set()
	love.graphics.setCanvas(self.canvas)
	love.graphics.clear()
end

function canvas:unset()
	love.graphics.setCanvas()
	love.graphics.setBlendMode("alpha", "premultiplied")
	love.graphics.setColor(1, 1, 1, 1)
	love.graphics.clear(0, 0, 0, 1)
	love.graphics.draw(self.canvas, self.offset.x, self.offset.y, 0, self.scale)
	love.graphics.setBlendMode("alpha")
end

function canvas:calculateScale()
	local windowSize = vector.new(love.graphics.getDimensions())
	local windowAspectRatio = windowSize.x / windowSize.y
	local canvasAspectRatio = self.size.x / self.size.y

	if windowAspectRatio < canvasAspectRatio then
		-- center the canvas vertically
		self.scale = windowSize.x / self.size.x
	else
		-- otherwise we have to center the canvas horizontally
		self.scale = windowSize.y / self.size.y
	end

	self.offset = (windowSize - self.size * self.scale) / 2
end