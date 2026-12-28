#!/bin/sh
# Plays the game without a window and checks how things move and hit each other.
#   ./test.sh                  every test
#   ./test.sh claws            only the tests with "claws" in their name
#   ./test.sh numbers          how strong bites, bumps and jumps are
#   ./test.sh balance 1 120    how much damage the turtle takes in 120 seconds of level 1
GAME=tests exec "$(dirname "$0")/run.sh" "$@"
