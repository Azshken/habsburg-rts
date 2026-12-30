class_name Hud
extends CanvasLayer
## Screen-space text: controls, per-regiment morale and the battle result.
## Reads Battle state only.

var _info: Label
var _morale: Label
var _villages: Label
var _economy: Label
var _recruit: Label
var _result: Label
var _battle: Battle


func _ready() -> void:
	layer = 10
	_info = Label.new()
	_info.position = Vector2(16, 12)
	_info.text = "Left-click — select blue · Right-click hold — aim march, release — execute\nW/S step · A/D sidestep (relative to facing) · Q/E hold — rotate · Shift+Q/E — accumulate 22.5° steps, release Shift to execute\n1/2/3 — line/column/square (4 s change) · R — about-face (1 s wind-up) · X — stop · SPACE — fire (only when halted & READY) · V — recruit at an owned village · Red fires on its own · Backspace — restart"
	_info.add_theme_font_size_override("font_size", 18)
	_info.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86))
	add_child(_info)

	# Task 005: morale for both regiments, under the controls text.
	_morale = Label.new()
	_morale.position = Vector2(16, 104)
	_morale.add_theme_font_size_override("font_size", 20)
	_morale.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86))
	add_child(_morale)

	# Task 009: village ownership counts, under the morale lines.
	_villages = Label.new()
	_villages.position = Vector2(16, 160)
	_villages.add_theme_font_size_override("font_size", 20)
	_villages.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86))
	add_child(_villages)

	# Task 010: powder and supplies stockpiles for both sides.
	_economy = Label.new()
	_economy.position = Vector2(16, 196)
	_economy.add_theme_font_size_override("font_size", 20)
	_economy.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86))
	add_child(_economy)

	# Task 011: recruit hint — shown while the blue regiment stands at an
	# owned village (key V recruits there).
	_recruit = Label.new()
	_recruit.position = Vector2(16, 228)
	_recruit.add_theme_font_size_override("font_size", 20)
	_recruit.add_theme_color_override("font_color", Color(0.85, 0.9, 0.8))
	add_child(_recruit)

	_result = Label.new()
	_result.position = Vector2(0, 240)
	_result.size = Vector2(1280, 240)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result.add_theme_font_size_override("font_size", 30)
	_result.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	_result.visible = false
	add_child(_result)


func refresh(b: Battle) -> void:
	_battle = b
	_morale.text = _morale_line("BLUE", b.player) + "\n" + _morale_line("RED", b.enemy)
	_villages.text = _village_line(b)
	_economy.text = _economy_line(b)
	_recruit.text = _recruit_line(b)
	_result.visible = b.over
	if not b.over:
		return
	if b.winner == Battle.Allegiance.PLAYER:
		_result.text = "BLUE REGIMENT WINS\nThe red regiment is destroyed — firing back changed who won.\n\nPress Backspace to restart"
	elif b.winner == Battle.Allegiance.ENEMY:
		_result.text = "RED REGIMENT WINS\nThe blue regiment is destroyed — hold fire and you lose.\n\nPress Backspace to restart"
	else:
		_result.text = "BOTH REGIMENTS BROKE\nEach side routed — neither can fight. A draw.\n\nPress Backspace to restart"


## One morale line per regiment (task 005/006/007): men, morale, formation and
## whether stand-ground is active, plus the panic countdown while routed.
func _morale_line(regiment_name: String, r: Regiment) -> String:
	var line := "%s · %d/%d men · morale %d / %d · %s" % [regiment_name, \
			r.soldiers, r.stats.starting_soldiers, maxi(0, roundi(r.morale)), \
			roundi(r.morale_max()), _formation_label(r)]
	if r.stand_ground_active:
		line += " · STAND GROUND"
	if r.routed:
		line += " · ROUTED — breaking away (%.0f s)" % r.panic_left_s
	return line


## Task 009: how many villages each side owns.
func _village_line(b: Battle) -> String:
	var neutral := 0
	var blue := 0
	var red := 0
	for v in b.villages:
		match v.owner:
			Village.Owner.PLAYER:
				blue += 1
			Village.Owner.ENEMY:
				red += 1
			_:
				neutral += 1
	return "Villages — neutral %d · blue %d · red %d" % [neutral, blue, red]


## Task 010: powder and supplies per side. Powder gates volleys (5 per shot);
## supplies are spent by recruiting at owned villages (task 011).
func _economy_line(b: Battle) -> String:
	return "Powder — blue %.0f · red %.0f    Supplies — blue %.0f · red %.0f" % [ \
			b.powder_player, b.powder_enemy, b.supplies_player, b.supplies_enemy]


## Task 011: recruit hint. While the blue regiment stands within an owned
## village's capture radius, show what V would add right now; otherwise stay
## empty. Mirrors the gates in Battle.recruit.
func _recruit_line(b: Battle) -> String:
	if b.over:
		return ""
	var v := b.player_recruit_village()
	if v == null:
		return ""
	var cost := b.economy.recruit_cost_per_soldier
	var room := b.economy.recruit_max_soldiers - b.player.soldiers
	var affordable := int(floor(b.supplies_player / cost))
	var added := mini(room, affordable)
	if added <= 0:
		if room <= 0:
			return "V — recruit: regiment is at the %d-man cap" % b.economy.recruit_max_soldiers
		return "V — recruit: not enough supplies (%.0f per man)" % cost
	return "V — recruit %d men at the village (%.0f supplies each)" % [added, cost]


func _unhandled_input(event: InputEvent) -> void:
	if _battle == null or _battle.over:
		return
	if event is InputEventKey and not event.echo and event.pressed:
		match event.keycode:
			KEY_1:
				_battle.player_change_formation(Regiment.Formation.LINE)
			KEY_2:
				_battle.player_change_formation(Regiment.Formation.COLUMN)
			KEY_3:
				_battle.player_change_formation(Regiment.Formation.SQUARE)


func _formation_label(r: Regiment) -> String:
	var current := _formation_name(r.formation)
	if r.is_changing_formation():
		return "%s→%s %.1fs" % [current, _formation_name(r.pending_formation), r.formation_change_left]
	return current


func _formation_name(formation: int) -> String:
	match formation:
		Regiment.Formation.LINE:
			return "LINE"
		Regiment.Formation.COLUMN:
			return "COLUMN"
		Regiment.Formation.SQUARE:
			return "SQUARE"
		_:
			return "LINE"
