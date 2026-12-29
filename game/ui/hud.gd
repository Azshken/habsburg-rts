class_name Hud
extends CanvasLayer
## Screen-space text: controls and the battle result. Reads Battle state only.

var _info: Label
var _result: Label


func _ready() -> void:
	layer = 10
	_info = Label.new()
	_info.position = Vector2(16, 12)
	_info.text = "Left-click — select blue · Right-click hold — aim march, release — execute\nW/S step · A/D sidestep (relative to facing) · Q/E hold — rotate · Shift+Q/E — accumulate 22.5° steps, release Shift to execute\nR — about-face (1 s wind-up) · X — stop · SPACE — fire (only when halted & READY) · Red fires on its own · Backspace — restart"
	_info.add_theme_font_size_override("font_size", 18)
	_info.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86))
	add_child(_info)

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
	_result.visible = b.over
	if not b.over:
		return
	if b.winner == Battle.Allegiance.PLAYER:
		_result.text = "BLUE REGIMENT WINS\nRed broke and routed — firing back changed who won.\n\nPress R to restart"
	else:
		_result.text = "RED REGIMENT WINS\nBlue broke and routed — hold fire and you lose.\n\nPress R to restart"
