class_name UnitStats
extends Resource
## Regiment stats. Lives in data/ so sim logic never hard-codes numbers.
## Values from GAME_MECHANICS.md ("[Ours]" sections — untested starting values).

@export var starting_soldiers: int = 120
@export var max_range_m: float = 200.0
@export var reload_seconds: float = 15.0
@export var morale_max: float = 100.0
@export var rout_morale: float = 30.0
@export var morale_per_hit: float = 1.5
## Movement (task 001): march speed in meters/second and turning rate in deg/s.
@export var march_speed_mps: float = 1.5
@export var turn_rate_deg_per_s: float = 10.0
## Keyboard controls (task 004, revised after playtest 1): the small turn step
## Shift+Q/E aims (180°/8). Plain Q/E is always a smooth hold — no tap timing.
@export var aim_turn_step_deg: float = 22.5
## About-face (task 004, playtest 2): wind-up delay before the 180° turn,
## in seconds. The soldiers turn in place where they stand.
@export var about_face_delay_s: float = 1.0
