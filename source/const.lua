DELTA = 1/60
MAX_SPEED = vector.new(300, 5200)
-- a tap jumps for the min time, which is enough to get on the turtle
MIN_JUMP_TIME = 0.08
MAX_JUMP_TIME = 0.15
-- a jump pressed this long before landing still counts
JUMP_MEMORY = 0.1
-- the cat can still jump this long after it lost the ground
JUMP_GRACE = 0.1
HIT_PARALYZE_TIME = 0.2
HIT_SAFE_TIME = 0.5

-- how far a locked cat slides to the middle of the turtle in a step
LOCK_SLIDE = 6
-- how far getting off the turtle moves the cat at once, to get it out of the lock. its picture catches up in a few steps
UNLOCK_DISTANCE = 50
UNLOCK_SLIDE_STEPS = 6

-- what a charging tank does to the cat. it can't do anything until it's over
THROW_SPEED = vector.new(520, 850)
THROW_TIME = 0.45

-- enough for rats and runners
POUNCE_DAMAGE = 20
POUNCE_RANGE = 130

-- how long the hammer takes to come down, and how long until the next swing
HAMMER_WINDUP = 0.25
HAMMER_TIME = 0.9

-- a turtle that carries the cat gets fast when nobody touches it for this long, and how long it takes to get there
RUN_DELAY = 3
RUN_GAIN = 4
-- how many times faster it is then
RUN_SPEED = 2.3

-- how long the player gets to see a boss die before the level ends
BOSS_DEATH_TIME = 1.5

SURFACE_FRICTION = 0.7
-- for a cat in the air which nobody steers
AIR_FRICTION = 0.92
RESTITUTION = 0.1

-- how many steps the game stands still for when they hit somebody. bullets hit too often for that
CLAW_FREEZE = 3
POUNCE_FREEZE = 4
HAMMER_FREEZE = 5
BOSS_DEATH_FREEZE = 12

-- how many pixels the camera shakes by, and for how long
POUNCE_SHAKE = 4
HAMMER_SHAKE = 3
EXPLOSION_SHAKE = 6
TANK_SHAKE = 8
KING_SHAKE = 8
CRUSH_SHAKE = 2
MAX_SHAKE = 8
SHAKE_TIME = 0.3

-- how long somebody is white after a hit
FLASH_TIME = 0.05

-- how tall the picture of the cat gets when it jumps, and when it lands at full speed
JUMP_STRETCH = 1.2
LANDING_SQUASH = 0.7

PROJECTILE_SPEED = 800
PROJECTILE_RANGE = 800

DIRECTION = {RIGHT = 1, LEFT = -1 }

JUMPING_FORCE = -19000
DISMOUNT_FORCE = -15000
RUNNING_FORCE = 6000
WALKING_FORCE = 1000
GRAVITY_FORCE = 4000
-- how much stronger gravity is while the cat falls. 1 makes the jump floaty
FALL_GRAVITY = 1.4

-- faster than anybody can move, so only somebody steady or a weak hit makes a difference sideways
BUMP_SPEED = vector.new(2500, -400)

AUDIO_RESOURCES_PATH = '/resources/audio/'
IMAGE_RESOURCES_PATH = '/resources/images/'

TEAMS =
{
	NEUTRAL = 'neutral',
	GOODSIDE = 'goodside',
	DARKSIDE = 'darkside'
}

--[[
	a and b or c <==> a ? b : c
	x = x or v <==> if not x then x=v end <==>
		if x = nil then x=v end
	x, y = y, x <==> swap 'x' for 'y'
	math.huge <==> Integer.MAX_INT
	do return end
	o:foo(x) <==> o.foo(o,x)
 ]]