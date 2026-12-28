Super Turtle Riding Cat
====
STRC is a moving tower defence game in which you (the Cat) ride the Turtle through waves of enemies, waging glorious war against them in your way to world domination.

Running
====
STRC runs on LÖVE 11.5. Unzip `love.app` from https://love2d.org into `.love/` (or `/Applications`), then:

    ./run.sh

| Input | Action |
| --- | --- |
| A / D, left / right | Move, or jump off the turtle |
| W, up, space | Jump |
| Left mouse, E | Attack: gun on the turtle, claws off it |
| R | Reload the gun |
| Esc, P | Pause and open the menu |
| Up / down and Enter, or the mouse | Pick from the menu |
| F11 | Fullscreen, also in the menu |
| F3 | Debug info. S spawns an enemy while it's on |

Rules
====
Get the turtle past the finish line.

* The turtle only walks while the cat rides it.
* Each wave is endless until the turtle passes the next signpost.
* The turtle takes the damage while the cat rides. When the cat gets back on, the turtle pays to heal it.
* The shell blocks shots at enemies right in front of the turtle. A red sign on the mouse shows when it's in the way.
* Clawing an enemy to death is the only way to get more ammo.

Waves are set in `source/level.lua`, enemies in `source/entities/Enemy.lua`.

Libraries
====
STRC is currently using these libraries:
* LÖVE - http://love2d.org
* HardonCollider - http://vrld.github.io/HardonCollider
* hump - http://vrld.github.io/hump/
* middleclass - http://github.com/kikito/middleclass/wiki
* TEsound - http://love2d.org/wiki/TEsound
