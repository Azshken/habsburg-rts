# Task 001: select and march

## Goal
The player moves a regiment into position, then decides when to fire.

## First
Look at the existing code. Reuse what is there. If marching already works, report that and stop.

## Rules
- Left-click selects the player's regiment. Right-click sets a destination.
- The regiment turns toward the destination and marches. Speed is stored in `data/`.
- A marching regiment cannot fire. Add this rule to GAME_MECHANICS.md.
- Movement logic goes in `sim/`, input and drawing in `view/`.
- If the code is not split that way yet, move only the parts this task touches.

## Done when
- The game runs with no errors.
- I can march into range, wait, and fire with Space.
- `tests/test_march.gd` (extends SceneTree, exits with code 1 on failure) passes:
  `godot --headless --path . --script tests/test_march.gd`

## Out of scope
Pathfinding, formations, sprites, enemy movement.
