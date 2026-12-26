extends Node2D

## Ворота между зонами: стена из пузырьков с табличкой-уровнем.
## Когда игрок достигает нужного уровня — ворота растворяются.

var req_level: int = 1
var zone_from: int = 0
var zone_name: String = ""

var _body: StaticBody2D
var _open: bool = false
var _time: float = 0.0
var _label: Label


func setup(p_pos: Vector2, p_zone_from: int) -> void:
	global_position = p_pos
	zone_from = p_zone_from
	var next_zone: Dictionary = GameData.ZONES[p_zone_from + 1]
	req_level = int(next_zone["req_level"])
	zone_name = String(next_zone["name"])

	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36, GameData.WORLD_BOTTOM + 200.0)
	shape.shape = rect
	shape.position = Vector2(0, GameData.WORLD_BOTTOM * 0.5 - p_pos.y)
	_body.add_child(shape)
	add_child(_body)

	_label = Label.new()
	_label.text = "Ур. %d\n%s" % [req_level, zone_name]
	_label.add_theme_font_size_override("font_size", 19)
	_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_label.add_theme_constant_override("outline_size", 6)
	_label.position = Vector2(-110, -70)
	_label.size = Vector2(220, 56)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)

	_refresh()
	GameState.level_up.connect(_on_level_up)


func _on_level_up(_new_level: int) -> void:
	_refresh()


func _refresh() -> void:
	_open = GameState.level >= req_level
	if _body != null:
		_body.collision_layer = 0 if _open else 1
	if _label != null:
		_label.visible = not _open


func is_open() -> bool:
	return _open


func refresh() -> void:
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _open:
		return
	var alpha: float = 0.35 + 0.15 * sin(_time * 2.0)
	var col := Color(0.55, 0.85, 1.0, alpha)
	# Колонна пузырьков от верха до низа мира.
	var y: float = -global_position.y - 100.0
	var y_end: float = GameData.WORLD_BOTTOM - global_position.y + 100.0
	var i: int = 0
	while y < y_end:
		var wob: float = sin(_time * 3.0 + float(i)) * 6.0
		var r: float = 9.0 + float((i * 7) % 8)
		draw_circle(Vector2(wob, y), r, col)
		draw_circle(Vector2(wob - r * 0.3, y - r * 0.3), r * 0.35, Color(1, 1, 1, alpha + 0.2))
		y += 34.0
		i += 1
	# Столбы из кораллов по краям.
	draw_circle(Vector2(-26, 0), 18.0, Color(0.45, 0.5, 0.55))
	draw_circle(Vector2(26, 0), 18.0, Color(0.45, 0.5, 0.55))
	draw_circle(Vector2(-26, -14), 10.0, Color(1.0, 0.55, 0.6))
	draw_circle(Vector2(26, -14), 10.0, Color(1.0, 0.55, 0.6))
