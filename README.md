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

How to play
====
Get the turtle past the finish line. It only walks while you're riding it, and it takes the damage for you. There are four levels, and a boss waits at the end of the last one.

On the turtle you have a gun. It never runs out, but it can't hit anything right in front of the shell. For that you have to jump off and use your claws, or the warhammer you find in the third level. You land with a pounce that hurts everybody around you. When you get back on, the turtle gives you some of its health.

Keep enemies away from the turtle for a few seconds and it starts to run, right over the small ones.

* **Rats** come in packs and pile up against the shell. Claw them all at once.
* **Clingers** hold on to the shell and drain the turtle. Claw them off.
* **Pigs** dive at the turtle and explode. Shoot them first.
* **Tanks** block the way, and bullets hardly scratch them. Jump over them when they charge, then hit them while they're dizzy.
* **Shield carriers** stop everything from the front. Get behind them, or break the shield with the hammer.
* **The Rat King** leaps at you. Get away before he lands, and hit him while he's dizzy.

Some enemies drop a heart for the turtle, or double damage for you. Grab it before it's gone.

To try things out, pick the debug level from the main menu. Nobody dies there, and you choose which enemies show up.

The original design
====
The game started as ten notebook pages in 2012. You can [read them](design/README.md), or see [which ideas](design/ideas.md) didn't make it into the game yet.

Libraries
====
STRC runs on [LÖVE](https://love2d.org) 11.5. These libraries are in `source/lib`:
* [HC](https://github.com/vrld/HC) (used to be HardonCollider), from December 2025
* [hump](https://github.com/vrld/hump), `timer` and `vector` from March 2021
* [middleclass](https://github.com/kikito/middleclass) 4.1.1
* [TEsound](https://github.com/drhayes/TESound) 1.3, with our own fixes for LÖVE 11
