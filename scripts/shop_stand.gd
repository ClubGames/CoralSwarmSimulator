extends Node2D

## Прилавок магазина — гигантская ракушка с жемчужиной. Магазин можно
## открыть кнопкой в любом месте, но у прилавка это особенно уютно.

var _time: float = 0.0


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
	draw_colored_polygon(_ellipse_points(Vector2(8, 22), 95, 34), Color(0, 0, 0, 0.18))
	var open_amt: float = 0.5 + 0.08 * sin(_time * 1.8)
	# Нижняя створка.
	draw_colored_polygon(_ellipse_points(Vector2(0, 20), 92, 34), Color(0.62, 0.42, 0.85))
	# Жемчужина внутри.
	var pearl_y: float = 2.0 - open_amt * 10.0
	draw_circle(Vector2(0, pearl_y), 24.0, Color(0.35, 0.85, 0.95, 0.25))
	draw_circle(Vector2(0, pearl_y), 16.0, Color(0.92, 0.98, 1.0))
	draw_circle(Vector2(-5, pearl_y - 6), 5.0, Color.WHITE)
	# Верхняя створка приоткрыта.
	var top := PackedVector2Array()
	for i: int in range(13):
		var f: float = float(i) / 12.0
		var a: float = PI * f
		top.append(Vector2(cos(a) * 92.0, 18.0 - sin(a) * 62.0 * (0.55 + open_amt * 0.5)))
	draw_colored_polygon(top, Color(0.85, 0.6, 0.95))
	# Рёбра веером.
	for i: int in range(7):
		var a2: float = PI * float(i) / 6.0
		var tip: Vector2 = Vector2(cos(a2) * 88.0, 18.0 - sin(a2) * 58.0 * (0.55 + open_amt * 0.5))
		draw_line(Vector2(0, 18), tip, Color(0.62, 0.4, 0.8), 3.0, true)
	# Табличка «МАГАЗИН» рисуется лейблом из main.
