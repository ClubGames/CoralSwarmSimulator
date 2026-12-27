extends Node2D

## Морской цветок поляны: у него есть прочность, он вспыхивает от ударов
## рыбок, роняет планктон и отрастает заново. Тип планктона — по зоне.

signal orb_spawned(from_pos: Vector2, ptype: String)
signal flower_died(flower: Node2D)

var zone_index: int = 0
var ptype: String = "sunny"
var max_hp: int = 6
var hp: int = 6
var active: bool = true

var _respawn_timer: float = 0.0
var _flash: float = 0.0
var _time: float = 0.0
var _seed: int = 0
var _shake: float = 0.0
var _redraw_t: float = 0.0


func setup(p_zone: int, p_pos: Vector2, p_seed: int) -> void:
	zone_index = p_zone
	global_position = p_pos
	_seed = p_seed
	var zone: Dictionary = GameData.ZONES[p_zone]
	ptype = String(zone["type"])
	max_hp = int(zone["flower_hp"])
	hp = max_hp
	add_to_group("flowers")


func is_alive() -> bool:
	return active and hp > 0


func take_hit(damage: int, _from_pos: Vector2) -> void:
	if not active:
		return
	hp -= damage
	_flash = 1.0
	_shake = 1.0
	# Каждый удар выбивает хотя бы одну пылинку планктона.
	orb_spawned.emit(global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 10.0)), ptype)
	Sound.play_pop()
	if hp <= 0:
		_die()


func _die() -> void:
	active = false
	hp = 0
	var zone: Dictionary = GameData.ZONES[zone_index]
	var yield_count: int = int(zone["flower_yield"])
	for i: int in range(yield_count):
		var offset: Vector2 = Vector2(randf_range(-42.0, 42.0), randf_range(-30.0, 30.0))
		orb_spawned.emit(global_position + offset, ptype)
	_respawn_timer = float(zone["respawn"]) * randf_range(0.8, 1.3)
	flower_died.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 4.0, 0.0)
	if not active:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			active = true
			hp = max_hp
			queue_redraw()
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 0.08
		queue_redraw()


func _petal_color() -> Color:
	var idx: int = GameData.plankton_index(ptype)
	var c: Color = GameData.PLANKTON_COLORS[idx]
	return c


func _draw() -> void:
	var wobble: float = sin(_time * 2.2 + float(_seed % 20)) * 3.0
	var shake_x: float = randf_range(-1.0, 1.0) * _shake * 4.0
	var base: Vector2 = Vector2(shake_x, 0)

	# Основание / коралловая ножка.
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-14, 16), base + Vector2(14, 16), base + Vector2(8, -6), base + Vector2(-8, -6),
	]), Color(0.32, 0.55, 0.38).darkened(0.25))
	# Тень.
	draw_circle(base + Vector2(0, 18), 17.0, Color(0, 0, 0, 0.14))

	if not active:
		# Отрастает: показываем маленький росток.
		var grow: float = clampf(1.0 - _respawn_timer / 3.0, 0.15, 1.0)
		draw_line(base + Vector2(0, 14), base + Vector2(0, 14 - 16.0 * grow), Color(0.3, 0.7, 0.35), 5.0, true)
		return

	var col: Color = _petal_color()
	if _flash > 0.0:
		col = col.lerp(Color.WHITE, _flash * 0.8)
	var petals: int = 6 + (_seed % 3) * 2
	var center: Vector2 = base + Vector2(wobble, -14)
	var petal_r: float = 15.0
	for i: int in range(petals):
		var a: float = TAU * float(i) / float(petals) + _time * 0.15 + float(_seed % 7)
		var pp: Vector2 = center + Vector2(cos(a), sin(a) * 0.82) * petal_r
		draw_circle(pp, 8.5, col)
		draw_circle(pp, 4.5, col.lightened(0.22))
	# Центр цветка.
	draw_circle(center, 8.0, Color(1.0, 0.85, 0.4))
	draw_circle(center, 4.0, Color(1.0, 0.95, 0.65))

	# Полоса прочности, когда цветок повреждён.
	if hp < max_hp:
		var frac: float = float(hp) / float(maxi(max_hp, 1))
		var bg := Rect2(-22, -52, 44, 6)
		draw_rect(bg, Color(0, 0, 0, 0.35))
		var fg := Rect2(-21, -51, 42.0 * frac, 4)
		draw_rect(fg, Color(0.45, 0.95, 0.5) if frac > 0.35 else Color(1.0, 0.5, 0.3))
