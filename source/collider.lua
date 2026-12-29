local HC = require('lib.HC')

local CELL_SIZE = 100

-- HC only knows who overlaps right now. this also remembers who touched in the last step, and who can't touch at all:
-- ghosts touch nobody, passive shapes don't touch each other, and neither do shapes in the same group
Collider = class('Collider')

function Collider:initialize(onTouch, onPart)
	self.onTouch, self.onPart = onTouch, onPart
	self.lastId = 0
	self:clear()
end

function Collider:clear()
	self.world = HC.new(CELL_SIZE)
	self.shapes = {}
	self.touching = {}
end

function Collider:add(shape)
	self.lastId = self.lastId + 1
	shape.id, shape.solidity = self.lastId, 'solid'
	self.shapes[shape.id] = shape
	return shape
end

function Collider:polygon(...) return self:add(self.world:polygon(...)) end
function Collider:rectangle(...) return self:add(self.world:rectangle(...)) end
function Collider:point(...) return self:add(self.world:point(...)) end

function Collider:remove(shape)
	self.world:remove(shape)
	self.shapes[shape.id] = nil
end

function Collider:setSolid(shape) shape.solidity = 'solid' end
function Collider:setGhost(shape) shape.solidity = 'ghost' end
function Collider:setPassive(shape) shape.solidity = 'passive' end
function Collider:setGroup(shape, group) shape.group = group end

function Collider:update(dt)
	local parted = self.touching
	self.touching = self:findTouching()

	for pair, contact in pairs(self.touching) do
		parted[pair] = nil
		self.onTouch(dt, unpack(contact))
	end
	for _, contact in pairs(parted) do self.onPart(dt, unpack(contact)) end
end

function Collider:findTouching()
	local touching = {}
	for _, shape in pairs(self.shapes) do
		if shape.solidity == 'solid' then
			for other in pairs(self.world:neighbors(shape)) do
				if self:shouldTest(shape, other) then
					local touches, x, y = shape:collidesWith(other)
					if touches then touching[shape.id .. ',' .. other.id] = { shape, other, x, y } end
				end
			end
		end
	end
	return touching
end

function Collider:shouldTest(shape, other)
	if other.solidity == 'ghost' or shape.group and shape.group == other.group then return false end
	-- two solid shapes find each other, so only the older one tests
	return other.solidity == 'passive' or shape.id < other.id
end
