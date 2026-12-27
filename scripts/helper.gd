extends Node2D

## Светящаяся рыбка-помощница: кружит вокруг игрока, а когда рядом есть
## морской цветок — подлетает и «запинывает» его инструментом игрока.
## Золотые рыбки бьют втрое сильнее.

var player = null
var is_golden: bool = false
var helper_index: int = 0

var _time: float = 0.0
var _orbit_phase: float = 0.0
var _target = null
var _attack_cd: float = 0.0
var _scan_timer: float = 0.0
var _vel: Vector2 = Vector2.ZERO


func setup(p_player, p_index: int, p_golden: bool) -> void:
	player = p_player
	helper_index = p_index
	is_golden = p_golden
	_orbit_phase = TAU * float(p_index % 8) / 8.0 + float(p_index / 8) * 0.7
	if p_player != null:
		global_position = p_player.global_position + Vector2(cos(_orbit_phase), sin(_orbit_phase)) * 90.0


func power() -> int:
	var base: int = GameState.tool_power()
	return base * 3 if is_golden else base


func _process(delta: float) -> void:
	_time += delta
	_attack_cd -= delta
	_scan_timer -= delta
	if player == null:
		return

	var backpack_is_full: bool = GameState.backpack_full()

	if _scan_timer <= 0.0:
		_scan_timer = 0.22
		_pick_target(backpack_is_full)

	if _target != null and not backpack_is_full:
		if not is_instance_valid(_target) or not _target.is_alive():
			_target = null
		else:
			# Не собираем, если цветок далеко от игрока (радиус инструмента).
			if global_position.distance_to(_target.global_position) > 0.0 and \
					player.global_position.distance_to(_target.global_position) > GameState.collect_radius():
				_target = null
			else:
				_fly_to(_target.global_position + Vector2(0, -18), 560.0, delta)
				if global_position.distance_to(_target.global_position) < 78.0 and _attack_cd <= 0.0:
					_attack_cd = 0.5
					_target.take_hit(power(), global_position)
	else:
		_target = null
		_orbit_phase += delta * 1.4
		var orbit_pos: Vector2 = player.global_position + Vector2(
			cos(_orbit_phase) * (95.0 + float(helper_index % 4) * 12.0),
			sin(_orbit_phase * 1.3) * 60.0 - 20.0 + sin(_time * 3.0 + float(helper_index)) * 8.0
		)
		_fly_to(orbit_pos, 420.0, delta)

	rotation = _vel.angle() + PI * 0.5 if _vel.length() > 12.0 else rotation
	queue_redraw()


func _fly_to(dest: Vector2, speed: float, delta: float) -> void:
	var to: Vector2 = dest - global_position
	var dist: float = to.length()
	if dist < 4.0:
		_vel = Vector2.ZERO
		return
	var desired: Vector2 = to.normalized() * minf(speed, dist * 6.0)
	_vel = _vel.lerp(desired, clampf(delta * 8.0, 0.0, 1.0))
	global_position += _vel * delta


func _pick_target(backpack_is_full: bool) -> void:
	_target = null
	if backpack_is_full or player == null:
		return
	var radius: float = GameState.collect_radius()
	var flowers: Array[Node] = get_tree().get_nodes_in_group("flowers")
	var best = null
	var best_score: float = INF
	for node: Node in flowers:
		var f = node
		if not f.has_method("is_alive") or not f.is_alive():
			continue
		var d_player: float = player.global_position.distance_to(f.global_position)
		if d_player > radius:
			continue
		# Два помощника на цветок достаточно — остальные ищут свою цель.
		var claimants: int = 0
		for other: Node in get_tree().get_nodes_in_group("helpers"):
			if other != self and other is Node2D:
				if other.has_method("current_target") and other.call("current_target") == f:
					claimants += 1
		if claimants >= 2:
			continue
		var score: float = global_position.distance_to(f.global_position)
		score += float((helper_index * 37) % 50)
		if score < best_score:
			best_score = score
			best = f
	_target = best


func current_target():
	return _target


func _ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	var wiggle: float = sin(_time * 14.0 + float(helper_index) * 1.7) * 4.0
	var body_col: Color = Color(1.0, 0.8, 0.25) if is_golden else Color(0.45, 0.9, 1.0)
	var glow_col: Color = Color(1.0, 0.85, 0.3, 0.22) if is_golden else Color(0.45, 0.9, 1.0, 0.22)

	# Свечение.
	draw_circle(Vector2.ZERO, 26.0, glow_col)
	# Хвост.
	var tail := PackedVector2Array([
		Vector2(0, 14), Vector2(-11, 26 + wiggle), Vector2(0, 22 + wiggle), Vector2(11, 26 + wiggle),
	])
	draw_colored_polygon(tail, body_col.darkened(0.15))
	# Тело рыбки (морда смотрит вверх, -Y).
	draw_colored_polygon(_ellipse_points(Vector2.ZERO, 11, 17), body_col)
	draw_colored_polygon(_ellipse_points(Vector2(0, -6), 8.5, 10), body_col.lightened(0.18))
	# Плавники.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, -2), Vector2(-20, 4 + wiggle * 0.5), Vector2(-8, 8),
	]), body_col.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([
		Vector2(9, -2), Vector2(20, 4 - wiggle * 0.5), Vector2(8, 8),
	]), body_col.darkened(0.1))
	# Глаз и корона золотой рыбки.
	draw_circle(Vector2(4, -10), 2.6, Color(0.05, 0.08, 0.12))
	if is_golden:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-8, -14), Vector2(-5, -22), Vector2(-1, -15), Vector2(2, -23), Vector2(5, -15), Vector2(8, -21), Vector2(9, -13),
		]), Color(1.0, 0.7, 0.15))
