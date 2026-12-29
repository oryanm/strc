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

function m.findEntry(corners, start, path)
	local enter, leave = 0, 1

	for i, from in ipairs(corners) do
		local to = corners[i % #corners + 1]
		local outX, outY = from.y - to.y, to.x - from.x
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