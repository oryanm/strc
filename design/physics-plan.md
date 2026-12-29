# Physics plan

The goal is collisions and movement that feel tight in an arcade way. This plan is for whoever works on it next, person or
agent. Tick a box when its check passes, and add what you learned that the next one needs.

## Rules

* Keep HardonCollider and leave LÖVE's physics (Box2D) off. The movement breaks physical rules on purpose: the cat is at
  full speed in 6 steps, it locks to the middle of the turtle, tanks ignore a push from the cat, and pigs dive on a fixed
  course. Box2D would only make sense for objects that have to stack, swing or tumble, and then only for those.
* The game moves in steps of 1/60 second (`DELTA`). Test the steps, not the frames.
* Write the failing test first, in `tests/tests.lua`. One fix is one commit.
* Movement and damage are tied to each other. Run `./test.sh numbers` and `./test.sh balance 1 120` (and level 2) before
  and after every change, and explain each number that moved.
* `LivingObject:calculatePositionDelta` counts the acceleration twice: the speed already includes it. Leave it alone unless
  you retune everything. Without it the cat, the turtle and every enemy get slower and jumps get lower.

## Order

Part 1 comes first, because it decides how contacts work. Parts 2 and 3 don't depend on each other. Part 2 edits
`Cat.lua` and `const.lua`. Part 3 edits drawing code and `main.lua`. Impact effects in part 3 need the moment of the hit,
which part 1 adds.

## Part 1: collisions

Measured before the fixes with `./test.sh` and `./test.sh numbers`.

| | Problem | Before | Check | Done |
| --- | --- | --- | --- | --- |
| 1 | Damage comes when a contact ends, not when it starts | The claws take 13 steps (217 ms) to hurt a clinger on the shell. A bullet flies through an enemy before it hurts, and hurts everybody it overlaps | `claws hurt a clinger`, `a bullet hurts as soon`, `a bullet hurts only one` | [x] |
| 2 | How often an enemy bites depends on how far it bounces | A shield carrier does 62 damage per second, a grunt 18 | `everybody bites the turtle` | [x] |
| 3 | The side of a contact is guessed from the angle between two centers | Walking into a rat lifts the cat 10 px, as if it landed on it | `walking into a rat` | [x] |
| 4 | A bump is a huge force that lasts one step | Everybody jumps 26 px in one step | `a bump never teleports` | [x] |
| 5 | The claws end above the feet | They miss a rat when the cat is 2 px up | `claws reach a rat` | [x] |
| 6 | Bullets are only checked where they are after each step | Four of ten shots at a corner of a rat pass through it. Shots at its middle always hit | `no bullet passes`, `a bullet hits the nearest` | [x] |
| 7 | A cat that stands at the edge of the screen is moved out of it | It drifts away 1 px a step until it falls off the world | `the cat stays on the screen` | [x] |
| 8 | The turtle stops when the shell and the cat stop touching, which already happened if the cat gets off while it bounces after a landing | The turtle walks away alone | `the turtle stops when the cat gets off` | [x] |

How contacts work now:

* `game:update` moves everybody first and settles the contacts after that. The other way around, everybody is drawn inside
  whatever they run into: the cat was up to 25 px in the ground for one step of every landing.
* Floors don't bounce anybody back. Whoever stands on one stays 0.5 px in it, which keeps the contact.
* `on_collide` in `main.lua` runs in every step while two shapes touch. `collide` only keeps them apart, with the shortest
  way out that HardonCollider passes along.
* `game:strikeContacts` runs when all of them are settled. `strike` decides whether to hit, `suffer` takes the hit, and
  `bump` throws whoever was hit. Don't change somebody's speed in `collide`: contacts come in any order, and the ground
  would undo it.
* `bite` in `ENEMIES` is the time between two bites. That and `damage` are all there is to balance.
* Bullets don't use the collider. They look along their whole step for the nearest enemy.
* Still open: the claws throw a tank 38 px instead of 74, and a shield carrier 18 px instead of 37, because they now push
  once and not in every step of the swing. Raise `steady` if that feels too weak.

## Part 2: jumping and landing

Running is good. Don't change it.

- [x] **Remember an early jump.** A jump pressed even one step before landing is lost. Remember it for about 0.1 seconds.
  Check: a jump pressed 1, 3 and 5 steps before landing jumps again. One pressed 15 steps before doesn't.
- [x] **Limit the jump without ground.** A cat that slides off the shell can jump in mid-air for as long as it falls, because
  `jumpTime` only counts after a jump. Allow it for about 0.1 seconds. Check: it can jump 3 steps after it leaves the
  ground, and can't after 15.
- [x] **Keep the direction on the turtle.** Press right in the middle of a jump on the turtle and hold it: the cat never gets
  off, because `Cat:run` only unlocks when `jumpTime` is 0. Check: it gets off when it lands. A cat that jumps *onto* the
  turtle while it holds a direction must still stay on.
- [x] **Brake in the air.** Let go in a jump and the cat drifts 139 px at full speed. Slow it down in the air, but less than
  on the ground. A cat that a tank throws doesn't brake. Check: the drift is less than 70 px.
- [x] **Slide into the lock.** Landing on the turtle moves the cat up to 28 px in one step. Spread it over about 5 steps. The
  gun must still work from the first one. Check: the cat never moves more than 10 px in a step.
- [x] **Fall faster than it rises.** Try 1.3 to 1.6 times the gravity on the way down. The height of the jump must stay the
  same (93 px for a tap, 162 px held), because it decides what the cat can get over. This one is about taste, so ask the
  owner to play it.

How it works now:

* `airTime` is 0 while the cat stands on something, `jumpTime` is 0 until it jumps. `Cat:canJump` needs both.
* A press sets `jumpWanted`, and `Cat:update` jumps as soon as it can. Every jump starts from a vertical speed of 0, or a
  jump in the middle of a fall or a bounce would have another height.
* `leaving` is a direction pressed in the air above the turtle. The cat gets off with it when it lands.
* A cat that leaps off the turtle, was thrown or was just hurt doesn't brake in the air.
* Constants to play with, all in `const.lua`: `JUMP_MEMORY`, `JUMP_GRACE`, `AIR_FRICTION`, `LOCK_SLIDE` and `FALL_GRAVITY`.
  `FALL_GRAVITY` is 1.4, and the owner hasn't played it yet. A full jump falls in 17 steps instead of 20, and a leap off the
  turtle lands 236 px away instead of 248 (231 since landing no longer hops).
* Getting off the turtle still moves the cat 50 px in one step (`Cat:unlock`), to get it out of the lock zone. Only its
  picture slides there, in 6 steps. Without the move every leap would be 50 px shorter.

## Part 3: drawing and impact

- [x] **Draw between the steps.** The game moves 60 times a second with vsync off, and draws the last step as it is. Set
  `vsync` to 1 in `conf.lua`, remember every object's previous position, and draw between the two with
  `accumulator / DELTA`. The camera needs the same. Don't blend across a jump like `moveTo` on unlock. Check: at 120 frames
  a second the cat moves in every frame. The turtle is too slow for that, it walks less than a pixel per frame.
- [x] **Freeze on impact.** Skip 2 to 4 steps when the claws or a pounce hit. Never for bullets, there are 12 a second.
- [x] **Shake the camera** a little for a pounce, an exploding pig and a tank that runs into the shell. `camera.rotation` and
  `camera:move` exist and nobody uses them.
- [x] **Flash white** when somebody is hurt, with a small shader. Tanks and shields already flash when something bounces off.
- [x] **Squash and stretch** the picture of the cat when it lands and jumps. The shape it collides with must not change.
- [x] **Dust and sparks** with `love.graphics.newParticleSystem`.
- [x] **Vary the pitch** of hits and shots by a few percent. `speakers:playSoundEffect` already takes a pitch.
- [x] **Load sounds once.** TEsound opens the file again for every sound (`love.audio.newSource(sound, "stream")`), also for
  every shot.
- [x] **Gamepad**, with rumble. The joystick module is off in `conf.lua`.

How drawing and impact work now:

* `game.blend` is how much of the last step is drawn. `GameObject:drawOffset` turns it into whole pixels, and `love.draw` moves
  every object's picture by that. An object that is put somewhere else at once can set `slide` to how far its
  picture stays behind, and shrink it every step.
* The game uses `camera._x`. Everything that draws uses `camera.viewX`, which also has the shake in it. Never let the game
  depend on the view.
* `game:freeze(steps)` skips steps, and `game.time` with them. `game:shake(pixels)` shakes the camera and the gamepad.
* `source/effects.lua` has the particles. There's one particle system for every color, because a color belongs to all
  particles of a system.
* Buttons and sticks of a gamepad press keys (`source/gamepad.lua`), so a new action only needs a key. The tests and a
  pretended gamepad work, but nobody has tried a real one yet.
* `./test.sh numbers` and `balance` differ a bit from run to run, because the order of contacts does. A bullet pushes a grunt
  by 1.9 or 2.8 px with the same code. Run them a few times before you blame a change.
* To play with, all in `const.lua`: `CLAW_FREEZE`, `POUNCE_FREEZE`, `POUNCE_SHAKE`, `EXPLOSION_SHAKE`, `TANK_SHAKE`, `FLASH_TIME`,
  `JUMP_STRETCH` and `LANDING_SQUASH`.
