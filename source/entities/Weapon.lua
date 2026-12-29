Weapon = class('Weapon', GameObject)
Weapon.sequence = 0

function Weapon:initialize(name, owner, shape)
	Weapon.sequence = Weapon.sequence + 1
	GameObject.initialize(self, name .. '#' .. Weapon.sequence, shape)
	self.owner = owner
	self.attacking = false
	self.damage = 0
	self.team = self.owner.team
	-- how far in front of its owner the weapon is held
	self.reach = 0
end

-- move to the side the owner is facing
function Weapon:followOwner()
	local x, y = self.owner.shape:center()
	self:moveTo(x + self.owner.direction * self.reach, y)
end

-- turning around moves it to the other side at once
function Weapon:drawOffset()
	return self.owner:drawOffset()
end

function Weapon:attack()
end

function Weapon:afterAttack()
end

function Weapon:safe()
end

function Weapon:reload()
end
