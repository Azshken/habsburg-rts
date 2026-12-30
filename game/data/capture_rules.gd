class_name CaptureRules
extends Resource
## Village capture values (task 009). Lives in data/ so sim logic never
## hard-codes numbers (SKILL.md). Values from GAME_MECHANICS.md
## "Villages and economy" — untested starting values.

## How close a regiment's centre must be to the village centre to hold it.
@export var capture_radius_m: float = 20.0
## How long one side must hold the cleared centre, uninterrupted, to capture.
@export var capture_hold_s: float = 10.0
