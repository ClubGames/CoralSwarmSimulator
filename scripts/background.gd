extends Node2D

## Подводный фон: следует за камерой и рисует видимую область —
## песок по зонам, камешки, ракушки, водоросли, кораллы, кристаллы,
## лаву, лучи света сверху и дальние силуэты. Всё процедурной графикой.

var camera: Camera2D = null
var _time: float = 0.0

const CELL: float = 170.0


func _ready() -> void:
	z_index = -100


func _process(delta: float) -> void:
	_time += delta
	if camera != null:
		global_position = camera.global_position
	queue_redraw()


func _hash2(x: int, y: int) -> int:
	var h: int = x * 374761393 + y * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return absi(h)


func _zone_tint_at(world_x: float) -> Color:
	var z: int = GameData.zone_at_x(world_x)
	return GameData.ZONES[z]["tint"]


func _draw() -> void:
	if camera == null:
		return
	var view_size: Vector2 = get_viewport_rect().size / camera.zoom
	var half: Vector2 = view_size * 0.5
	var left: float = global_position.x - half.x
	var right: float = global_position.x + half.x
	var top: float = global_position.y - half.y
	var bottom: float = global_position.y + half.y

	# Песок с мягким градиентом по зонам (вертикальные полосы).
	var strips: int = 10
	var strip_w: float = (right - left) / float(strips)
	for i: int in range(strips):
		var wx: float = left + strip_w * (float(i) + 0.5)
		var c: Color = _zone_tint_at(wx)
		# Лёгкое затемнение книзу для глубины.
		var rect := Rect2(
			-half.x + strip_w * float(i) - 4.0,
			-half.y - 4.0,
			strip_w + 8.0,
			view_size.y + 8.0
		)
		draw_rect(rect, c.darkened(0.06))

	# Вода сверху: полупрозрачная синяя дымка.
	draw_rect(Rect2(-half.x - 4, -half.y - 4, view_size.x + 8, view_size.y * 0.45), Color(0.2, 0.6, 0.85, 0.10))

	# Дальние силуэты (большая сетка, низкая непрозрачность).
	var big_cell: float = 520.0
	var gx0: int = int(floor((left - big_cell) / big_cell))
	var gx1: int = int(floor((right + big_cell) / big_cell))
	var gy0: int = int(floor((top - big_cell) / big_cell))
	var gy1: int = int(floor((bottom + big_cell) / big_cell))
	for gx: int in range(gx0, gx1 + 1):
		for gy: int in range(gy0, gy1 + 1):
			var h: int = _hash2(gx * 7 + 11, gy * 13 + 5)
			if h % 3 != 0:
				continue
			var center := Vector2(
				float(gx) * big_cell + float(h % 300) + 100.0 - global_position.x,
				float(gy) * big_cell + float((h / 7) % 300) + 100.0 - global_position.y
			)
			var zone: int = GameData.zone_at_x(center.x + global_position.x)
			var tint: Color = GameData.ZONES[zone]["tint"]
			draw_circle(center, 130.0 + float(h % 90), tint.darkened(0.28) * Color(1, 1, 1, 0.35))

	# Мелкие декорации по сетке.
	var cx0: int = int(floor((left - CELL) / CELL))
	var cx1: int = int(floor((right + CELL) / CELL))
	var cy0: int = int(floor((top - CELL) / CELL))
	var cy1: int = int(floor((bottom + CELL) / CELL))
	for gx: int in range(cx0, cx1 + 1):
		for gy: int in range(cy0, cy1 + 1):
			var h: int = _hash2(gx, gy)
			var wx: float = float(gx) * CELL + float(h % 130)
			var wy: float = float(gy) * CELL + float((h / 13) % 130)
			var local := Vector2(wx - global_position.x, wy - global_position.y)
			var zone: int = GameData.zone_at_x(wx)
			var decor: String = String(GameData.ZONES[zone]["decor"])
			_draw_decor(local, h, decor, zone)

	# Лучи света от поверхности.
	var ray_alpha: float = 0.05 + 0.015 * sin(_time * 0.7)
	for i: int in range(4):
		var rx: float = fmod(float(i) * 420.0 + _time * 22.0 + float(i * 137), view_size.x + 600.0) - 300.0 - half.x
		var pts := PackedVector2Array([
			Vector2(rx, -half.y),
			Vector2(rx + 90.0, -half.y),
			Vector2(rx + 260.0, half.y),
			Vector2(rx + 120.0, half.y),
		])
		draw_colored_polygon(pts, Color(0.8, 0.95, 1.0, ray_alpha))

	# Дрейфующий планктон в воде (крошечные блёстки).
	for i: int in range(36):
		var hx: int = _hash2(i * 31 + 7, int(_time * 0.35) + i)
		var px: float = fmod(float(hx % 10007), view_size.x) - half.x
		var py: float = fmod(float((hx / 17) % 10007) + _time * (6.0 + float(i % 5) * 2.0), view_size.y) - half.y
		draw_circle(Vector2(px, py), 2.0, Color(1, 1, 1, 0.25))


func _half_view_y() -> float:
	# Высота обзора в мировых единицах (половина).
	if camera == null:
		return 0.0
	return (get_viewport_rect().size / camera.zoom).y * 0.5


func _draw_decor(p: Vector2, h: int, decor: String, _zone: int) -> void:
	var kind: int = h % 10
	match decor:
		"kelp":
			if kind < 5:
				_draw_seaweed(p, h, 1.5)
			elif kind < 7:
				draw_circle(p, 7.0 + float(h % 6), Color(0.45, 0.48, 0.42))
			else:
				_draw_shell(p, h)
		"coral":
			if kind < 4:
				_draw_coral(p, h, Color(1.0, 0.5, 0.65))
			elif kind < 6:
				_draw_seaweed(p, h, 1.0)
			elif kind < 8:
				_draw_starfish(p, h)
			else:
				_draw_shell(p, h)
		"deep":
			if kind < 3:
				_draw_crystal(p, h)
			elif kind < 5:
				_draw_coral(p, h, Color(0.45, 0.6, 0.95))
			elif kind < 7:
				draw_circle(p, 9.0 + float(h % 8), Color(0.22, 0.26, 0.34))
			else:
				_draw_shell(p, h)
		"vent":
			if kind < 3:
				_draw_lava_crack(p, h)
			elif kind < 5:
				draw_circle(p, 10.0 + float(h % 9), Color(0.3, 0.27, 0.25))
			elif kind < 7:
				_draw_coral(p, h, Color(1.0, 0.55, 0.3))
			else:
				_draw_shell(p, h)
		_: # reef
			if kind < 3:
				_draw_seaweed(p, h, 1.0)
			elif kind < 5:
				_draw_coral(p, h, Color(1.0, 0.62, 0.5))
			elif kind < 7:
				draw_circle(p, 6.0 + float(h % 6), Color(0.62, 0.6, 0.52))
			elif kind < 9:
				_draw_shell(p, h)
			else:
				_draw_starfish(p, h)


func _draw_seaweed(p: Vector2, h: int, scale_mul: float) -> void:
	var blades: int = 2 + (h % 3)
	for i: int in range(blades):
		var bx: float = p.x + float(i - blades / 2) * 12.0
		var height: float = (46.0 + float((h / (i + 2)) % 40)) * scale_mul
		var sway: float = sin(_time * 2.0 + float(h % 10) + float(i)) * 9.0
		var col: Color = Color(0.16, 0.62, 0.3) if i % 2 == 0 else Color(0.22, 0.72, 0.36)
		var prev := Vector2(bx, p.y)
		for s: int in range(1, 5):
			var f: float = float(s) / 4.0
			var pt := Vector2(bx + sway * f * f, p.y - height * f)
			draw_line(prev, pt, col, 6.0 * scale_mul, true)
			prev = pt


func _draw_coral(p: Vector2, h: int, col: Color) -> void:
	var branches: int = 3 + (h % 3)
	for i: int in range(branches):
		var ang: float = -PI * 0.5 + (float(i) / float(maxi(branches - 1, 1)) - 0.5) * 1.5
		var branch_len: float = 22.0 + float((h / (i + 2)) % 26)
		var tip: Vector2 = p + Vector2(cos(ang), sin(ang)) * branch_len
		draw_line(p, tip, col.darkened(0.15), 7.0, true)
		draw_circle(tip, 6.0, col.lightened(0.12))
	draw_circle(p, 8.0, col.darkened(0.2))


func _draw_shell(p: Vector2, h: int) -> void:
	var col: Color = Color(1.0, 0.85, 0.7) if h % 2 == 0 else Color(0.9, 0.75, 0.95)
	draw_circle(p, 9.0, col)
	for i: int in range(4):
		var ang: float = float(i) * 0.5 - 0.6
		draw_line(p, p + Vector2(cos(ang), sin(ang)) * 10.0, col.darkened(0.3), 2.0, true)


func _draw_starfish(p: Vector2, h: int) -> void:
	var pts := PackedVector2Array()
	var rot: float = float(h % 360) * 0.01
	for i: int in range(10):
		var r: float = 13.0 if i % 2 == 0 else 6.0
		var a: float = rot + float(i) * TAU / 10.0
		pts.append(p + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, Color(1.0, 0.55, 0.25))
	draw_circle(p, 3.5, Color(1.0, 0.7, 0.4))


func _draw_crystal(p: Vector2, h: int) -> void:
	var col: Color = Color(0.45, 0.85, 1.0, 0.85)
	var tall: float = 26.0 + float(h % 22)
	var pts := PackedVector2Array([
		p + Vector2(-9, 0), p + Vector2(0, -tall), p + Vector2(9, 0),
	])
	draw_colored_polygon(pts, col)
	var pts2 := PackedVector2Array([
		p + Vector2(8, 2), p + Vector2(17, -tall * 0.6), p + Vector2(20, 2),
	])
	draw_colored_polygon(pts2, col.darkened(0.25))


func _draw_lava_crack(p: Vector2, h: int) -> void:
	var prev: Vector2 = p + Vector2(-26, 0)
	for i: int in range(1, 4):
		var pt: Vector2 = p + Vector2(-26.0 + float(i) * 17.0, float((h / i) % 13) - 6.0)
		draw_line(prev, pt, Color(1.0, 0.45, 0.12), 4.0, true)
		draw_line(prev, pt, Color(1.0, 0.75, 0.3), 1.6, true)
		prev = pt
