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
