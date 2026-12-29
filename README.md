Super Turtle Riding Cat
====
STRC is a moving tower defence game in which you (the Cat) ride the Turtle through waves of enemies, waging glorious war against them in your way to world domination.

Running
====
STRC runs on LÖVE 11.5. Unzip `love.app` from https://love2d.org into `.love/` (or `/Applications`), then:

    ./run.sh

| Input | Gamepad | Action |
| --- | --- | --- |
| A / D, left / right | Left stick, D-pad | Move, or jump off the turtle |
| W, up, space | A | Jump |
| Mouse | Right stick | Aim |
| Left mouse, E | X, right trigger or shoulder | Attack: gun on the turtle, claws or hammer off it |
| R | Y | Reload the gun |
| Q | B | Switch between the claws and the hammer |
| Esc, P | Start | Pause and open the menu |
| Up / down and Enter, or the mouse | Left stick or D-pad, A | Pick from the menu |
| F11 | | Fullscreen, also in the menu |
| F3 | | Debug info. S spawns an enemy while it's on |

Rules
====
Get the turtle past the finish line. There are four levels. The second one brings new enemies, in the third one the cat finds a warhammer, and the fourth one ends with a boss instead of a finish line.

* The turtle only walks while the cat rides it.
* When nobody has touched the shell for a few seconds, the turtle gets faster and faster. At full speed it stretches its neck, and runs over rats, grunts and runners. Each of them costs it some speed, so a pack of rats stops it. Anything that hurts it, a clinger, a tank in its way or the cat getting off makes it slow at once.
* The cat slides off the sides of the shell. Keep moving towards the middle to climb up from there.
* Each wave is endless until the turtle passes the next signpost.
* The turtle takes the damage while the cat rides. When the cat gets back on, the turtle pays to heal it.
* The gun never runs out, it only has to reload. But the shell blocks shots at whoever is right in front of the turtle. A red sign on the mouse shows when it's in the way.

Pigs are the gun's job: they stop for a moment when they're close, dive at the turtle and explode. Shoot them before they hit it.

Reasons to jump off:

* Rats come in packs and pile up against the shell, where the gun can't reach them. One swing of the claws gets everybody in reach.
* Tanks stop the turtle. Bullets hardly scratch their armour. They charge at the cat when it's on foot, and get dizzy when they miss: jump over them, and then a hit of the claws tears a plate off. That also clears their head, so it's one hit for every charge they miss. If they don't miss, they throw the cat back. A pounce always tears a plate off. Running into the shell makes them dizzy for longer, but it hurts the turtle. A charge also tramples any other enemy in its way.
* Shield carriers stop every bullet and the claws too, as long as they face you. Jump over them and claw them from behind before they turn around, which takes them a second.
* Clingers run to the shell and hold on to it, where the gun can't reach them. Each one drains the turtle and slows it down until the claws get it off.
* Landing after jumping off is a pounce. It hurts everybody around and throws them away from the turtle.
* From the third level on the cat has a warhammer next to its claws. New weapons are added to the ones it has, and it starts with the newest. Switching waits for the end of a swing. The hammer takes a moment to come down and is less than half as fast as the claws, but it hits harder and reaches further. It breaks a shield from the front, and after that bullets get through. It always tears a plate off a tank, but only really hurts it while it's dizzy or has no plates left.
* The Rat King waits at the end of the fourth level and blocks the turtle. Its fur stops most of every hit. It crouches, and then leaps at the cat, or at the turtle if the cat rides it or hides behind it. Run away or jump over the wave when it lands: a leap that only hits the ground makes it dizzy, and then every hit counts, also those of the gun. Every now and then it calls rats. It gets faster the more it's hurt, and when it dies everybody else does too.
* Dead enemies sometimes drop a heart for the turtle or double damage for the cat, and tanks always do. They're gone after a few seconds, and only the cat can pick them up.

Levels, their waves and what the cat fights with are set in `source/level.lua`, enemies in `source/entities/Enemy.lua`.

The original design from 2012-13 is transcribed in [design](design/README.md), with a list of the [ideas](design/ideas.md)
that aren't in the game yet. What's next for movement and collisions is in the [physics plan](design/physics-plan.md).

Tests
====
`./test.sh` plays the game without a window and checks how things move and hit each other. `./test.sh numbers` and
`./test.sh balance 1 120` print how strong bites and bumps are, to compare before and after a change. The results of `balance` differ a lot from run to run, so compare several. `./test.sh boss 4` lets a
simple player fight the boss of level 4, once from the turtle and once on foot with each weapon. The player of `balance` never gets off the turtle, unless there's
`clear` after the seconds: then it jumps off to clear the shell.

Debug level
====
Pick it from the main menu. The cat has all of its weapons, the level never ends, nobody comes by themselves, and the cat and the turtle get their health back instead of dying. The menu at the top adds enemies: number keys put them where the mouse is, clicking brings them in from the right, and 0 removes everybody. New kinds of enemies show up in it by themselves.

Libraries
====
STRC is currently using these libraries:
* LÖVE - http://love2d.org
* HardonCollider - http://vrld.github.io/HardonCollider
* hump - http://vrld.github.io/hump/
* middleclass - http://github.com/kikito/middleclass/wiki
* TEsound - http://love2d.org/wiki/TEsound
