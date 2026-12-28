local m = math

function m.clampv(v, min, max)
	return vector.new(math.clamp(v.x, min.x, max.x), math.clamp(v.y, min.y, max.y))
end

function m.clamp(x, min, max)
	return x < min and min or (x > max and max or x)
end

function m.sign(x)
	return x > 0 and 1 or x < 0 and -1 or 0
end

-- how far along the path it gets into a convex shape: 0 is the start, 1 is the end. nil if it doesn't.
-- the corners go clockwise when y points up
function m.findEntry(corners, start, path)
	local enter, leave = 0, 1

	-- it's inside while it's on the inner side of every edge
	for i, from in ipairs(corners) do
		local to = corners[i % #corners + 1]
		local outX, outY = from.y - to.y, to.x - from.x
		-- how far out it starts, and how much further the path takes it
		local distance = (start.x - from.x) * outX + (start.y - from.y) * outY
		local change = path.x * outX + path.y * outY

		if change < 0 then
			enter = m.max(enter, -distance / change)
		elseif change > 0 then
			leave = m.min(leave, -distance / change)
		elseif distance > 0 then
			return nil
		end
	end

	if enter <= leave then return enter end
end

math = m