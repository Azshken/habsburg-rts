class_name UnitStats
extends Resource
## Regiment stats. Lives in data/ so sim logic never hard-codes numbers.
## Values from GAME_MECHANICS.md ("[Ours]" sections — untested starting values).

@export var starting_soldiers: int = 120
@export var max_range_m: float = 200.0
@export var reload_seconds: float = 15.0
## Morale (task 005). Maximum = morale_base + command_figure_morale per living
## command figure + kill_morale_bonus per kills_per_morale_bonus kills. Command
## figures (officer, drummer, flag bearer) start alive, counted on the regiment.
## Morale drains on hits (flank/rear multiply it), routs at rout_morale.
@export var morale_base: float = 65.0
@export var starting_command_figures: int = 3
@export var command_figure_morale: float = 10.0
@export var kill_morale_bonus: float = 1.0
@export var kills_per_morale_bonus: int = 5
@export var morale_per_hit: float = 1.25
@export var flank_rear_morale_mult: float = 1.5
## An attack landing more than flank_rear_angle_deg off the target's facing
## (measured from the target toward the attacker) is flank or rear.
@export var flank_rear_angle_deg: float = 60.0
## Passive regen (task 007): slower, and only outside combat.
@export var morale_regen_per_s: float = 0.25
@export var rout_morale: float = 30.0
## Rout and panic (task 007). A routed regiment panics: no control, no firing;
## it flees away from the enemy at panic_speed_mps until it is out of the
## enemy's shooting range or panic_s has elapsed, whichever comes first. Then
## it halts and the player regains control with panic_recover_morale.
@export var panic_speed_mps: float = 10.0
@export var panic_s: float = 20.0
@export var panic_recover_morale: float = 40.0
## Combat state (task 007): starts when the regiment fires or is fired at and
## ends combat_end_s after the last such event. Passive morale regen only
## happens outside combat.
@export var combat_end_s: float = 60.0
## Morale won back per hit landed while firing, capped at the current maximum.
@export var fire_hit_morale: float = 0.5
## Movement (task 001): march speed in meters/second and turning rate in deg/s.
## March speed 3.0 (playtest round 1, task 005): 1.5 took minutes to contact on
## the 300 m field; 3 m/s — top of historical double-quick pace — closes the
## 160 m start to charge range (~10 m) in ~25 s closing, ~50 s marching alone.
## Backward steps (task 007) are slower than the forward march.
@export var march_speed_mps: float = 3.0
@export var backward_speed_mps: float = 1.0
@export var turn_rate_deg_per_s: float = 10.0
## Formations (task 006). Changing formation takes formation_change_s; while a
## change is pending the regiment gets no formation bonus. Column multiplies the
## normal march speed. Stand-ground starts after the formation's idle time and
## reduces incoming morale loss by stand_ground_morale_reduction.
@export var formation_change_s: float = 4.0
@export var column_march_speed_multiplier: float = 1.5
@export var stand_ground_line_idle_s: float = 60.0
@export var stand_ground_square_idle_s: float = 5.0
@export var stand_ground_morale_reduction: float = 0.25
## Formation slots (task 008): slot spacing in metres — depth along facing and
## width across it — and how many files a line and a column spread across.
## The square is sized from these so its ring is a world square. re_form_speed_mps
## is how fast soldiers run from their old position to the new slot during a
## change (faster than the march, like a double-quick to your place).
@export var slot_depth_m: float = 3.0
@export var slot_width_m: float = 6.0
## The square packs tighter than the line frontage: walls at this spacing read
## as a dense hollow block instead of a spread-out ring.
@export var square_slot_spacing_m: float = 2.0
@export var line_files: int = 30
@export var column_files: int = 6
@export var re_form_speed_mps: float = 6.0
## Keyboard controls (task 004, revised after playtest 1): the small turn step
## Shift+Q/E aims (180°/8). Plain Q/E is always a smooth hold — no tap timing.
@export var aim_turn_step_deg: float = 22.5
## About-face (task 004, playtest 2): wind-up delay before the 180° turn,
## in seconds. The soldiers turn in place where they stand.
@export var about_face_delay_s: float = 1.0
