extends Node3D

## Светящаяся рыбка-помощница в 3D: сегментированное тело с полосками,
## виляющий хвост, корона у золотой. Собирает планктон, качает bond
## (уровень повышает мощность) и ускоряется, пока зажат инструмент.

signal bond_gained(idx: int)

var player = null
var is_golden: bool = false
var helper_index: int = 0

var _time: float = 0.0
var _orbit_phase: float = 0.0
var _target = null
var _attack_cd: float = 0.0
var _scan_timer: float = 0.0
var _vel: Vector3 = Vector3.ZERO

var _colored: Array[MeshInstance3D] = []
var _tail_pivot: Node3D
var _fin_l: Node3D
var _fin_r: Node3D
var _crown: Node3D


func setup(p_player, p_index: int, p_golden: bool) -> void:
	player = p_player
	helper_index = p_index
	is_golden = p_golden
	_orbit_phase = TAU * float(p_index % 8) / 8.0 + float(p_index / 8) * 0.7
	_build()
	set_golden_visual()
	if p_player != null:
		global_position = p_player.global_position + Vector3(cos(_orbit_phase), 0, sin(_orbit_phase)) * 3.0 + Vector3(0, 1.8, 0)


func _body_color() -> Color:
	return Color(1.0, 0.8, 0.25) if is_golden else Color(0.45, 0.9, 1.0)


func _build() -> void:
	var col: Color = _body_color()
	var energy: float = 1.15 if is_golden else 0.75
	var main_mat := MeshBuilder.mat(col, energy)
	# Сегменты тела: голова крупнее, хвост сужается.
	_colored.append(MeshBuilder.sphere(self, Vector3(0, 0, -0.28), 0.3, main_mat, Vector3(0.9, 0.85, 1.05)))
	_colored.append(MeshBuilder.sphere(self, Vector3(0, 0, 0.08), 0.31, main_mat, Vector3(0.85, 0.8, 1.1)))
	_colored.append(MeshBuilder.sphere(self, Vector3(0, 0.01, 0.4), 0.24, main_mat, Vector3(0.8, 0.72, 1.0)))
	# Светлое брюшко.
	_colored.append(MeshBuilder.sphere(self, Vector3(0, -0.13, -0.1), 0.24, MeshBuilder.mat(col.lightened(0.4), energy * 0.6), Vector3(0.75, 0.6, 1.5)))
	# Полоски-кольца (тонкие цилиндры вдоль тела).
	var stripe_mat := MeshBuilder.mat(col.darkened(0.25), energy * 0.8)
	MeshBuilder.cyl(self, Vector3(0, 0, -0.05), 0.285, 0.285, 0.09, stripe_mat, Vector3(90, 0, 0))
	MeshBuilder.cyl(self, Vector3(0, 0, 0.28), 0.24, 0.24, 0.08, stripe_mat, Vector3(90, 0, 0))
	# Хвост: пивот с раздвоённым плавником.
	_tail_pivot = Node3D.new()
	_tail_pivot.position = Vector3(0, 0, 0.58)
	add_child(_tail_pivot)
	_colored.append(MeshBuilder.box(_tail_pivot, Vector3(0, 0.14, 0.2), Vector3(0.05, 0.34, 0.4), MeshBuilder.mat(col.darkened(0.15), energy * 0.7), Vector3(-24, 0, 0)))
	_colored.append(MeshBuilder.box(_tail_pivot, Vector3(0, -0.14, 0.2), Vector3(0.05, 0.34, 0.4), MeshBuilder.mat(col.darkened(0.15), energy * 0.7), Vector3(24, 0, 0)))
	# Спинной плавник.
	_colored.append(MeshBuilder.cone(self, Vector3(0, 0.34, 0.12), 0.16, 0.4, MeshBuilder.mat(col.darkened(0.08), energy * 0.7), Vector3(-18, 0, 0)))
	# Боковые плавники на пивотах.
	_fin_l = Node3D.new()
	_fin_l.position = Vector3(-0.3, -0.08, -0.1)
	add_child(_fin_l)
	_colored.append(MeshBuilder.box(_fin_l, Vector3(-0.2, 0, 0), Vector3(0.4, 0.05, 0.3), MeshBuilder.mat(col.darkened(0.1), energy * 0.6), Vector3(0, 18, 0)))
	_fin_r = Node3D.new()
	_fin_r.position = Vector3(0.3, -0.08, -0.1)
	add_child(_fin_r)
	_colored.append(MeshBuilder.box(_fin_r, Vector3(0.2, 0, 0), Vector3(0.4, 0.05, 0.3), MeshBuilder.mat(col.darkened(0.1), energy * 0.6), Vector3(0, -18, 0)))
	# Глаза с бликами и рот.
	var eye_mat := MeshBuilder.mat(Color(0.05, 0.08, 0.12))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(self, Vector3(0.19 * side, 0.09, -0.48), 0.075, eye_mat)
		MeshBuilder.sphere(self, Vector3(0.19 * side - 0.025, 0.13, -0.53), 0.028, MeshBuilder.mat(Color.WHITE, 1.2))
	MeshBuilder.box(self, Vector3(0, -0.14, -0.56), Vector3(0.16, 0.05, 0.05), MeshBuilder.mat(Color(0.1, 0.2, 0.3)))
	# Корона золотой рыбки.
	_crown = Node3D.new()
	_crown.position = Vector3(0, 0.3, -0.2)
	add_child(_crown)
	var gold := MeshBuilder.mat(Color(1.0, 0.72, 0.18), 0.9)
	for i: int in range(3):
		MeshBuilder.cone(_crown, Vector3(-0.16 + float(i) * 0.16, 0.1, 0), 0.08, 0.24, gold)
	MeshBuilder.sphere(_crown, Vector3(0, 0.24, 0), 0.055, MeshBuilder.mat(Color(1.0, 0.45, 0.55), 1.2))


func set_golden_visual() -> void:
	var col: Color = _body_color()
	var energy: float = 1.35 if is_golden else 0.75
	for mi: MeshInstance3D in _colored:
		var kind: int = _colored.find(mi)
		var c: Color = col
		match kind:
			3:
				c = col.lightened(0.4)
			4, 5, 6, 7, 8, 9, 10:
				c = col.darkened(0.15)
		mi.material_override = MeshBuilder.mat(c, energy * (0.7 if kind >= 3 else 1.0))
	if _crown != null:
		_crown.visible = is_golden


func set_golden(v: bool) -> void:
	is_golden = v
	set_golden_visual()


func power() -> int:
	var base: float = float(GameState.tool_power()) * GameState.helper_power_mult(helper_index)
	if is_golden:
		base *= 3.0
	return maxi(int(round(base)), 1)


func current_target():
	return _target


func _process(delta: float) -> void:
	_time += delta
	_attack_cd -= delta
	_scan_timer -= delta
	if player == null:
		return

	if _tail_pivot != null:
		_tail_pivot.rotation.y = sin(_time * 11.0 + float(helper_index) * 1.7) * 0.55
	var flap: float = sin(_time * 9.0 + float(helper_index)) * 0.4
	if _fin_l != null:
		_fin_l.rotation.z = flap
	if _fin_r != null:
		_fin_r.rotation.z = -flap

	var backpack_is_full: bool = GameState.backpack_full()
	if _scan_timer <= 0.0:
		_scan_timer = 0.22
		_pick_target(backpack_is_full)

	if _target != null and not backpack_is_full:
		if not is_instance_valid(_target) or not _target.is_alive():
			_target = null
		elif player.global_position.distance_to(_target.global_position) > GameState.collect_radius_3d():
			_target = null
		else:
			_fly_to(_target.global_position + Vector3(0, 1.15, 0), 30.0, delta)
			if global_position.distance_to(_target.global_position + Vector3(0, 0.9, 0)) < 2.8 and _attack_cd <= 0.0:
				# Зажатый инструмент ускоряет удары (как удержание ЛКМ в Bee Swarm).
				_attack_cd = 0.32 if GameState.tool_active else 0.5
				_target.take_hit(power(), global_position)
				bond_gained.emit(helper_index)
	else:
		_target = null
		_orbit_phase += delta * 1.35
		var r: float = 3.1 + float(helper_index % 4) * 0.8
		var orbit_pos: Vector3 = player.global_position + Vector3(
			cos(_orbit_phase) * r,
			1.9 + sin(_time * 3.0 + float(helper_index)) * 0.35,
			sin(_orbit_phase) * r
		)
		_fly_to(orbit_pos, 24.0, delta)

	if _vel.length() > 1.2:
		var target_yaw: float = atan2(-_vel.x, -_vel.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))


func _fly_to(dest: Vector3, speed: float, delta: float) -> void:
	var to: Vector3 = dest - global_position
	var dist: float = to.length()
	if dist < 0.15:
		_vel = Vector3.ZERO
		return
	var desired: Vector3 = to.normalized() * minf(speed, dist * 5.0)
	_vel = _vel.lerp(desired, clampf(delta * 7.0, 0.0, 1.0))
	global_position += _vel * delta


func _pick_target(backpack_is_full: bool) -> void:
	_target = null
	if backpack_is_full or player == null:
		return
	var radius: float = GameState.collect_radius_3d()
	var flowers: Array[Node] = get_tree().get_nodes_in_group("flowers")
	var best = null
	var best_score: float = INF
	for node: Node in flowers:
		var f = node
		if not f.has_method("is_alive") or not f.is_alive():
			continue
		if player.global_position.distance_to(f.global_position) > radius:
			continue
		var claimants: int = 0
		for other: Node in get_tree().get_nodes_in_group("helpers"):
			if other != self and other.has_method("current_target") and other.call("current_target") == f:
				claimants += 1
		if claimants >= 2:
			continue
		var score: float = global_position.distance_to(f.global_position) + float((helper_index * 37) % 50) * 0.05
		if score < best_score:
			best_score = score
			best = f
	_target = best
