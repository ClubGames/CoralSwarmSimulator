extends Node2D

## NPC-обитатель океана: черепаха, осьминог, краб, рыба-фонарь, креветка.
## Имя над головой и значок «!» / «?» по состоянию квеста.

var npc_id: String = "turtle"
var display_name: String = ""

var _time: float = 0.0
var _name_label: Label
var _mark_label: Label


func setup(p_id: String, p_pos: Vector2) -> void:
	npc_id = p_id
	global_position = p_pos
	var info: Dictionary = GameData.NPC_INFO.get(p_id, {})
	display_name = String(info.get("name", p_id))

	_name_label = Label.new()
	_name_label.text = display_name
	_name_label.add_theme_font_size_override("font_size", 17)
	_name_label.add_theme_color_override("font_color", Color.WHITE)
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_name_label.add_theme_constant_override("outline_size", 6)
	_name_label.position = Vector2(-70, -108)
	_name_label.size = Vector2(140, 24)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name_label)

	_mark_label = Label.new()
	_mark_label.add_theme_font_size_override("font_size", 30)
	_mark_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_mark_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_mark_label.add_theme_constant_override("outline_size", 8)
	_mark_label.position = Vector2(-14, -92)
	_mark_label.size = Vector2(28, 36)
	_mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_mark_label)
	_refresh_mark()


func _ready() -> void:
	add_to_group("npcs")
	GameState.quest_changed.connect(_refresh_mark)


func _refresh_mark() -> void:
	if _mark_label == null:
		return
	if GameState.quest_is_from(npc_id):
		_mark_label.text = "?" if GameState.quest_can_complete() else "…"
		_mark_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.55) if GameState.quest_can_complete() else Color(0.85, 0.9, 1.0))
	else:
		_mark_label.text = "!"


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	var bob: float = sin(_time * 2.0 + float(npc_id.hash() % 10)) * 3.0
	draw_colored_polygon(_ellipse_points(Vector2(6, 12), 40, 26), Color(0, 0, 0, 0.18))
	match npc_id:
		"octopus":
			_draw_octopus(bob)
		"crab":
			_draw_crab(bob)
		"angler":
			_draw_angler(bob)
		"shrimp":
			_draw_shrimp(bob)
		_:
			_draw_turtle(bob)


func _draw_turtle(bob: float) -> void:
	var c: Vector2 = Vector2(0, bob)
	draw_colored_polygon(_ellipse_points(c + Vector2(0, 6), 38, 28), Color(0.22, 0.5, 0.26))
	draw_colored_polygon(_ellipse_points(c + Vector2(0, 2), 30, 21), Color(0.3, 0.62, 0.32))
	for i: int in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.4
		draw_circle(c + Vector2(cos(a), sin(a)) * 15.0 + Vector2(0, 2), 6.0, Color(0.38, 0.7, 0.38))
	# Голова и ласты.
	draw_circle(c + Vector2(0, -26), 13.0, Color(0.45, 0.75, 0.42))
	draw_circle(c + Vector2(-5, -30), 2.2, Color(0.05, 0.1, 0.05))
	draw_circle(c + Vector2(5, -30), 2.2, Color(0.05, 0.1, 0.05))
	draw_arc(c + Vector2(0, -27), 6.0, 0.4, PI - 0.4, 10, Color(0.05, 0.1, 0.05), 2.0, true)
	draw_colored_polygon(_ellipse_points(c + Vector2(-36, 16), 13, 8), Color(0.45, 0.75, 0.42))
	draw_colored_polygon(_ellipse_points(c + Vector2(36, 16), 13, 8), Color(0.45, 0.75, 0.42))
	draw_colored_polygon(_ellipse_points(c + Vector2(-28, -14), 12, 7), Color(0.45, 0.75, 0.42))
	draw_colored_polygon(_ellipse_points(c + Vector2(28, -14), 12, 7), Color(0.45, 0.75, 0.42))


func _draw_octopus(bob: float) -> void:
	var c: Vector2 = Vector2(0, bob)
	for i: int in range(6):
		var a: float = PI * 0.15 + float(i) * (PI * 0.7 / 5.0)
		var sway: float = sin(_time * 3.0 + float(i) * 1.3) * 7.0
		var base: Vector2 = c + Vector2(cos(a), sin(a)) * 18.0 + Vector2(0, 10)
		var tip: Vector2 = base + Vector2(0, 30) + Vector2(sway, 0)
		draw_line(base, tip, Color(0.68, 0.42, 0.95), 11.0, true)
		draw_circle(tip, 6.0, Color(0.78, 0.55, 1.0))
	draw_colored_polygon(_ellipse_points(c + Vector2(0, -6), 30, 26), Color(0.72, 0.45, 0.98))
	draw_circle(c + Vector2(-10, -12), 3.2, Color.WHITE)
	draw_circle(c + Vector2(10, -12), 3.2, Color.WHITE)
	draw_circle(c + Vector2(-10, -12), 1.7, Color(0.08, 0.05, 0.15))
	draw_circle(c + Vector2(10, -12), 1.7, Color(0.08, 0.05, 0.15))
	draw_arc(c + Vector2(0, -4), 8.0, 0.5, PI - 0.5, 12, Color(0.3, 0.15, 0.45), 2.4, true)


func _draw_crab(bob: float) -> void:
	var c: Vector2 = Vector2(0, bob)
	for side: int in [-1, 1]:
		for i: int in range(3):
			var y: float = 8.0 + float(i) * 10.0
			draw_line(c + Vector2(float(side) * 30.0, y), c + Vector2(float(side) * 52.0, y + 10.0 + sin(_time * 4.0 + float(i)) * 3.0), Color(0.8, 0.25, 0.18), 5.0, true)
	# Клешни.
	draw_circle(c + Vector2(-42, -20), 15.0, Color(0.95, 0.4, 0.28))
	draw_circle(c + Vector2(42, -20), 15.0, Color(0.95, 0.4, 0.28))
	draw_circle(c + Vector2(-46, -27), 8.0, Color(0.85, 0.3, 0.2))
	draw_circle(c + Vector2(46, -27), 8.0, Color(0.85, 0.3, 0.2))
	# Тело и глаза на стебельках.
	draw_colored_polygon(_ellipse_points(c + Vector2(0, 4), 34, 24), Color(0.95, 0.42, 0.3))
	draw_line(c + Vector2(-10, -14), c + Vector2(-12, -30), Color(0.8, 0.25, 0.18), 4.0, true)
	draw_line(c + Vector2(10, -14), c + Vector2(12, -30), Color(0.8, 0.25, 0.18), 4.0, true)
	draw_circle(c + Vector2(-12, -32), 5.5, Color.WHITE)
	draw_circle(c + Vector2(12, -32), 5.5, Color.WHITE)
	draw_circle(c + Vector2(-12, -32), 2.6, Color(0.08, 0.05, 0.05))
	draw_circle(c + Vector2(12, -32), 2.6, Color(0.08, 0.05, 0.05))
	draw_arc(c + Vector2(0, 2), 10.0, 0.6, PI - 0.6, 12, Color(0.5, 0.15, 0.1), 2.4, true)


func _draw_angler(bob: float) -> void:
	var c: Vector2 = Vector2(0, bob)
	draw_colored_polygon(_ellipse_points(c, 34, 27), Color(0.16, 0.2, 0.34))
	draw_colored_polygon(_ellipse_points(c + Vector2(0, 8), 26, 17), Color(0.22, 0.28, 0.44))
	# Пасть с зубами.
	draw_arc(c + Vector2(0, -2), 17.0, 0.15 * PI, 0.85 * PI, 16, Color(0.5, 0.65, 0.9), 3.0, true)
	for i: int in range(5):
		var a: float = PI * (0.25 + float(i) * 0.125)
		var tp: Vector2 = c + Vector2(0, -2) + Vector2(cos(a), sin(a)) * 17.0
		draw_colored_polygon(PackedVector2Array([
			tp + Vector2(-3, 0), tp + Vector2(3, 0), tp + Vector2(0, 7),
		]), Color(0.92, 0.95, 1.0))
	# Фонарик на антенне.
	var bulb: Vector2 = c + Vector2(16, -44) + Vector2(sin(_time * 2.0) * 4.0, 0)
	draw_arc(c + Vector2(6, -20), 26.0, -PI * 0.55, -PI * 0.08, 14, Color(0.3, 0.4, 0.6), 3.0, true)
	draw_circle(bulb, 13.0, Color(1.0, 0.95, 0.55, 0.3))
	draw_circle(bulb, 6.0, Color(1.0, 0.95, 0.6))
	# Глаза.
	draw_circle(c + Vector2(-11, -14), 4.0, Color(0.6, 0.95, 1.0))
	draw_circle(c + Vector2(11, -14), 4.0, Color(0.6, 0.95, 1.0))


func _draw_shrimp(bob: float) -> void:
	var c: Vector2 = Vector2(0, bob)
	# Хвост закручен.
	for i: int in range(4):
		var seg_c: Vector2 = c + Vector2(-float(i) * 13.0, 12.0 - float(i) * 5.0)
		draw_circle(seg_c, 15.0 - float(i) * 2.0, Color(1.0, 0.6, 0.38).darkened(float(i) * 0.06))
	# Тело.
	draw_colored_polygon(_ellipse_points(c + Vector2(8, -4), 26, 18), Color(1.0, 0.62, 0.4))
	# Голова и глаз с очками вулканолога.
	draw_circle(c + Vector2(30, -8), 14.0, Color(1.0, 0.66, 0.45))
	draw_rect(Rect2(c.x + 18, c.y - 16, 30, 12), Color(0.15, 0.15, 0.18, 0.85))
	draw_circle(c + Vector2(28, -10), 3.4, Color(0.1, 0.08, 0.08))
	# Усики.
	var sway: float = sin(_time * 3.5) * 6.0
	draw_line(c + Vector2(40, -16), c + Vector2(62, -38 + sway), Color(1.0, 0.66, 0.45), 3.0, true)
	draw_line(c + Vector2(36, -20), c + Vector2(50, -44 - sway), Color(1.0, 0.66, 0.45), 3.0, true)
	# Ножки.
	for i: int in range(3):
		draw_line(c + Vector2(18.0 - float(i) * 12.0, 8), c + Vector2(12.0 - float(i) * 12.0, 26), Color(0.95, 0.5, 0.32), 4.0, true)
