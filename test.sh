#!/bin/sh
# Plays the game without a window and checks how things move and hit each other.
#   ./test.sh                  every test
#   ./test.sh claws            only the tests with "claws" in their name
#   ./test.sh numbers          how strong bites, bumps and jumps are
#   ./test.sh balance 1 120    how much damage the turtle takes in 120 seconds of level 1.
#                              it differs a lot from run to run, so compare several
#   ./test.sh balance 1 120 clear    the same, but the cat jumps off to clear the shell
#   ./test.sh boss 4           how a simple player does against the boss of level 4
GAME=tests exec "$(dirname "$0")/run.sh" "$@"
