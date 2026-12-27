extends Node2D

## Жемчужный конвертер («ульей» из Bee Swarm): дайвер рядом — планктон
## превращается в ракушки. Скорость зависит от инструмента.

signal converted(units: int, shells_gained: int)

var player: Node2D = null
var convert_range: float = 240.0

var _timer: float = 0.0
var _time: float = 0.0
var _active_now: bool = false


func _process(delta: float) -> void:
	_time += delta
	_active_now = false
	if player != null and is_instance_valid(player):
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= convert_range and GameState.plankton_total() > 0:
			_active_now = true
			_timer += delta
			var rate: float = 6.0 + float(GameState.tool_tier) * 4.0 # единиц в секунду
			var interval: float = 1.0 / rate
			while _timer >= interval:
				_timer -= interval
				var result: Array = GameState.convert_plankton(1)
				if int(result[0]) > 0:
					converted.emit(1, int(result[1]))
					GameState.add_xp(1)
		else:
			_timer = 0.0
	queue_redraw()


func _ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	# Зона работы.
	if _active_now:
		var pulse: float = 0.16 + 0.05 * sin(_time * 5.0)
		draw_circle(Vector2.ZERO, convert_range, Color(1.0, 0.85, 0.4, pulse))

	# Тень и скала основания.
	draw_colored_polygon(_ellipse_points(Vector2(10, 30), 120, 45), Color(0, 0, 0, 0.18))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-110, 40), Vector2(-80, -70), Vector2(-30, -110),
		Vector2(40, -115), Vector2(85, -70), Vector2(110, 40),
	]), Color(0.42, 0.4, 0.45))

	# Башенки кораллового замка.
	_draw_tower(Vector2(-62, -120), 34.0, Color(1.0, 0.55, 0.6))
	_draw_tower(Vector2(0, -150), 42.0, Color(1.0, 0.65, 0.45))
	_draw_tower(Vector2(62, -120), 34.0, Color(0.95, 0.5, 0.75))

	# Центральный купол и жемчужина.
	draw_circle(Vector2(0, -88), 34.0, Color(1.0, 0.7, 0.4))
	var pearl_pulse: float = 1.0 + sin(_time * 2.5) * 0.08
	draw_circle(Vector2(0, -92), 17.0 * pearl_pulse, Color(1.0, 0.97, 0.92))
	draw_circle(Vector2(-5, -99), 5.0 * pearl_pulse, Color(1, 1, 1))
	# Вход-арка.
	draw_colored_polygon(_ellipse_points(Vector2(0, 16), 34, 40), Color(0.12, 0.1, 0.2))
	draw_arc(Vector2(0, 8), 36.0, PI, TAU, 20, Color(1.0, 0.8, 0.4), 5.0, true)
	# Светящиеся окошки.
	draw_circle(Vector2(-62, -128), 6.0, Color(1.0, 0.9, 0.5, 0.9))
	draw_circle(Vector2(0, -160), 7.0, Color(1.0, 0.9, 0.5, 0.9))
	draw_circle(Vector2(62, -128), 6.0, Color(1.0, 0.9, 0.5, 0.9))


func _draw_tower(pos: Vector2, r: float, col: Color) -> void:
	draw_rect(Rect2(pos.x - r * 0.62, pos.y, r * 1.24, 130.0), col.darkened(0.12))
	draw_circle(pos + Vector2(0, 4), r, col)
	draw_circle(pos + Vector2(-r * 0.5, -4), r * 0.45, col.darkened(0.05))
	draw_circle(pos + Vector2(r * 0.5, -4), r * 0.45, col.darkened(0.05))
	draw_circle(pos + Vector2(0, -r * 0.4), r * 0.4, col.lightened(0.1))
