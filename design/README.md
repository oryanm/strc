# The original design

Ten notebook pages from 2012-13, transcribed from the scans in this folder. The wording is as written. Plain spelling
slips are fixed, "cheeze" and "lazer" stay. *Italics are not on the page*: they describe a drawing or say what's
unclear.

What the game already does, and what's still waiting here, is in [ideas.md](ideas.md).

| Page | About |
| --- | --- |
| [1](#page-1-the-first-picture) | The first picture: weapons, enemies, objectives |
| [2](#page-2-movement-health-attacking) | Movement, health, attacking |
| [3](#page-3-another-game) | Another game |
| [4](#page-4-camera-and-waves) | Camera and waves |
| [5](#page-5-the-concept) | The concept in words |
| [6](#page-6-graphics-and-hud) | Graphics and HUD |
| [7](#page-7-physics) | Physics |
| [8](#page-8-melee-weapons-and-the-cat) | Melee weapons and the cat |
| [9](#page-9-theory-of-fun-and-aiming) | Theory of Fun, and aiming |
| [10](#page-10-the-core-loop) | The core loop |

The flowcharts are Mermaid files (`.mmd`), each with an `.svg` exported from it. The sketches are plain SVG.

## Page 1: the first picture

[Scan](scan0001.jpg) · [diagram](diagrams/scene.svg)

| Objectives | Enemies |
| --- | --- |
| save / conquer the world | aliens |
| get the cheeze | popular shit |
| rescue the princess | flying pigs |

![The cat on the turtle with its weapons, and enemies coming](diagrams/scene.svg)

* The turtle: move forward all the time.
* Jump. From the turtle: lazer and frag. In the air: boomerang / retractable arm.
* On foot: sword or warhammer, less health.
* "Cats don't like free falling." *It points at the angry face of the cat in the air.*
* Enemies coming to kill tur[tle]. *The word runs off the page.*

*Upside down on the same page, about how a jump loses its force. JF is the jump force:*

    0%  -> JF
    10% -> 90% JF

*In the top corner is a scribble, maybe a signature.*

## Page 2: movement, health, attacking

[Scan](scan0002.jpg) · [diagram](diagrams/lock-zone.svg)

**Movement / control**

* Locking: cat will lock to turtle by entering the lock zone.
* Unlocking: pressing Shift + left / right will unlock the cat from turtle.

**Health**

* Turtle is a tank and so health is very high.
* Cat is medium health.
* While locked, only turtle takes damage.
* Damage taken while not locked will be restored from turtle health when re-locked.

**Attacking**

* Long range: only when on turtle. Use with RMB, aim with mouse.
* Melee: only when off the turtle. Use with LMB / <u>no aim</u>.
* Secondary fire: RMB.

*All three buttons were written over. LMB for melee is clear. Long range might have been meant as LMB too, since RMB is
also the secondary fire.*

![The lock zone above the turtle, and what moves the turtle](diagrams/lock-zone.svg)

## Page 3: another game

[Scan](scan0003.jpg)

*Notes for a falling blocks game, not for this one: the seven pieces, each of them in a 4x4 grid, and a field drawn on its
side with rows numbered 0 to 21. One grid hangs over the edge of the field.*

    ##    #    #   #    #    #   ##
    ##   ##   ##   ##   #    #    #
          #   #     #   #   ##    #
                        #

*Next to it are small drawings without any text: an eye, a tube with an eye in it, a tile of cobblestones with a spiral
in two of its corners, and two square heads with a mouth, an eye and an ear.*

## Page 4: camera and waves

[Scan](scan0004.jpg) · [camera](diagrams/camera.svg) · [level](diagrams/level.svg)

![The screen moves over the map with the turtle](diagrams/camera.svg)

*The screen starts at the edge of the map, and then moves along with the turtle.*

![A level is a row of waves](diagrams/level.svg)

* Moving tower defence.
* Waves are infinite. Only moving the turtle past a certain point will end a wave.

## Page 5: the concept

[Scan](scan0005.jpg)

**Concept.** The game is a moving tower defence in which you as the cat defend the tower (the turtle) until it reaches the
end of the level.

**Setting.** The game will be set in a fiction world where anything is possible.

**Game structure.** There will be a number of worlds, each world with its own style. Each world would be comprised of a
number of levels. Every level is comprised of a number of waves which gets harder as the level progresses. A wave will only
end once the tower has passed a certain point (waves are endless by number of enemies). A level is clear once all waves has
ended. A boss wave is an option at the end of a level. The number of waves in a level and levels in a world will depend on
the gameplay dynamics.

**Players.** The player controls the cat and his job is to protect the turtle's health and kill the enemies on screen. A
number of players can work together in co-op. They will stack their cats on top of the turtle, forming a cat tower.

**Action.** Players will be free to move around the screen at any time. While on the turtle the player will be using a
long-range weapon. While on the ground the player will have a short-range melee weapon.

## Page 6: graphics and HUD

[Scan](scan0006.jpg)

**Graphics.** The game will be a side scrolling game. The camera will follow the turtle in a way that it will stay in the
first 25% of the screen. Characters, objects and landscapes will be 2D drawn (Mario style).

**HUD.** The HUD will display the health of every living thing on the screen above or below it. There will be a sort of a map
indicating where on the level the turtle is and how many waves are ahead. The HUD will also display the weapons the player
holds and any special powers he has.

## Page 7: physics

[Scan](scan0007.jpg) · [diagram](diagrams/update-loop.mmd)

![One step of the physics](diagrams/update-loop.svg)

*An earlier try next to it: update -> Set&lt;Objects&gt; -> object: calcNewPosition. "Update" is crossed out there. So is a
line under "collide", probably "with Earth => A => Object".*

## Page 8: melee weapons and the cat

[Scan](scan0008.jpg) · [diagram](diagrams/weapons.svg)

![Melee weapons and the area they hit](diagrams/weapons.svg)

*The only words on this page are "¼ arc", "1.5 br" and "3 br". The names of the weapons are
a guess. One more pair of swings is crossed out.*

*The rest of the page is the cat:*

* *Standing up, seen from the front: striped head with whiskers, big muscles, boxing glove or bracer, wide trousers with a
  belt, big shoes, curly tail.*
* *Two small fighters: one throws a punch, the other has a sword on its belt.*
* *Two round heads: one from the side, one from the front.*
* *Three steps of a small box coming off a big one, while the big one sinks. Maybe the head and the body when somebody
  dies.*

## Page 9: Theory of Fun, and aiming

[Scan](scan0009.jpg) · [game atom](diagrams/game-atom.mmd) · [aiming](diagrams/aiming.svg)

"Theory of fun - Raph Koster"

![Statistical resource, verb and in-world object feed each other, and a friend helps](diagrams/game-atom.svg)

![Aiming the gun, and the vectors behind it](diagrams/aiming.svg)

## Page 10: the core loop

[Scan](scan0010.jpg) · [diagram](diagrams/core-loop.mmd)

![How the game feeds itself](diagrams/core-loop.svg)

*This is page 9 applied to this game. The question mark is on the page: what does progress in the level give back to the
player? The list with coins, XP and space stands alone in the corner, and looks like a first answer.*

*Below it is a cross made of five squares, maybe a health pack.*

## Games to look at

*From `temp/tut.txt` in the 2013 archive, above a list of pixel art tutorials:* Fez, Braid, Bastion?, Eternal Daughter, The
Iconoclasts, Metroid, Metal Slug.
