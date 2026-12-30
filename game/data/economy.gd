class_name EconomyRules
extends Resource
## Powder and supplies values (task 010). Lives in data/ so sim logic never
## hard-codes numbers (SKILL.md). Values from GAME_MECHANICS.md
## "Villages and economy" and docs/C2_MODDING_REFERENCE.md (Austrian fusilier:
## 5 coal per shot, 20 food + 5 iron per man) — untested starting values.

## Each side's powder and supplies at the start of a battle (untested).
## 100 powder = 20 volleys: enough for a prototype firefight at the 160 m
## start; captured villages (30 powder/min each) sustain longer battles.
@export var starting_powder: float = 100.0
@export var starting_supplies: float = 50.0
## Production per village owned by a side, per second.
@export var powder_per_village_per_s: float = 0.5
@export var supplies_per_village_per_s: float = 1.0
## Powder one volley consumes from the shooter's stockpile (C2 reference:
## 5 coal per shot). A side with less than this cannot fire.
@export var powder_per_volley: float = 5.0
## Recruit (task 011): supplies spent per soldier added when a regiment
## reinforces at an owned village. C2 reference (Austrian fusilier PRICE):
## 20 food + 5 iron = 25 resources per man — our starting value, untested.
@export var recruit_cost_per_soldier: float = 25.0
## Hard cap on a regiment's size (task 011): reinforcements replace
## casualties but never push a regiment past this. 120 = one full squad.
@export var recruit_max_soldiers: int = 120