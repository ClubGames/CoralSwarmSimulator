extends Node3D

## Морской цветок поляны в 3D: стебель, лепестки-шарики по типу планктона
## зоны, вспышка и покачивание от ударов рыбок, отрастание ростком.

signal orb_spawned(from_pos: Vector3, ptype: String)
signal flower_died(flower: Node3D)

var zone_index: int = 0
var ptype: String = "sunny"
var max_hp: int = 6
var hp: int = 6
var active: bool = true

var _respawn_timer: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0
var _time: float = 0.0
var _seed: float = 0.0
var _total_respawn: float = 3.5

var _top: Node3D
var _head: Node3D
var _sprout: MeshInstance3D
var _petal_mat: StandardMaterial3D
var _hp_root: Node3D
var _hp_fg: MeshInstance3D


func setup(p_zone: int, p_pos: Vector3, p_seed: int) -> void:
	zone_index = p_zone
	p_pos.y = TerrainHeight.height(p_pos.x, p_pos.z)
	global_position = p_pos
	_seed = float(p_seed % 100) * 0.37
	var zone: Dictionary = GameData.ZONES[p_zone]
	ptype = String(zone["type"])
	max_hp = int(zone["flower_hp"])
	hp = max_hp
	_total_respawn = float(zone["respawn"])
	add_to_group("flowers")
	_build()


func _build() -> void:
	var idx: int = GameData.plankton_index(ptype)
	var col: Color = GameData.PLANKTON_COLORS[idx] if idx >= 0 else Color.WHITE
	var green := MeshBuilder.mat(Color(0.22, 0.62, 0.32))
	var green_dark := MeshBuilder.mat(Color(0.16, 0.48, 0.26))

	# Камешек-основание и листья.
	MeshBuilder.sphere(self, Vector3(0, 0.14, 0), 0.5, MeshBuilder.mat(Color(0.45, 0.42, 0.38)), Vector3(1.2, 0.45, 1.2))
	MeshBuilder.sphere(self, Vector3(0.4, 0.12, 0.15), 0.3, green_dark, Vector3(1.3, 0.35, 0.7), Vector3(0, 30, 0))
	MeshBuilder.sphere(self, Vector3(-0.38, 0.12, -0.1), 0.28, green_dark, Vector3(1.3, 0.35, 0.7), Vector3(0, -50, 0))

	_top = Node3D.new()
	add_child(_top)
	MeshBuilder.cyl(_top, Vector3(0, 0.4, 0), 0.11, 0.16, 0.55, green)
	MeshBuilder.cyl(_top, Vector3(0.05, 0.78, 0), 0.08, 0.11, 0.5, green, Vector3(-10, 0, 7))

	# Уникальный материал лепестков для вспышек при ударах.
	_petal_mat = StandardMaterial3D.new()
	_petal_mat.albedo_color = col
	_petal_mat.roughness = 0.7
	_petal_mat.emission_enabled = true
	_petal_mat.emission = Color(col.r, col.g, col.b)
	_petal_mat.emission_energy_multiplier = 0.45

	_head = Node3D.new()
	_head.position = Vector3(0, 1.05, 0)
	_top.add_child(_head)
	MeshBuilder.sphere(_head, Vector3.ZERO, 0.24, MeshBuilder.mat(Color(1.0, 0.84, 0.38), 0.35))
	var petals: int = 8
	for i: int in range(petals):
		var a: float = TAU * float(i) / float(petals)
		var pp := Vector3(cos(a) * 0.44, -0.1, sin(a) * 0.44)
		MeshBuilder.sphere(_head, pp, 0.21, _petal_mat, Vector3(1.35, 0.55, 1.35), Vector3(14, -rad_to_deg(a), 0))
	# Внутреннее кольцо лепестков поменьше и посветлее.
	var inner_mat := MeshBuilder.mat(col.lightened(0.3), 0.3)
	for i2: int in range(5):
		var a2: float = TAU * float(i2) / 5.0 + 0.4
		MeshBuilder.sphere(_head, Vector3(cos(a2) * 0.24, 0.08, sin(a2) * 0.24), 0.13, inner_mat, Vector3(1.2, 0.6, 1.2), Vector3(20, -rad_to_deg(a2), 0))
	# Тычинки-шарики на тонких ножках + шишечки в центре.
	for i3: int in range(3):
		var a3: float = TAU * float(i3) / 3.0 + 0.9
		var base3 := Vector3(cos(a3) * 0.12, 0.1, sin(a3) * 0.12)
		MeshBuilder.cyl(_head, base3 + Vector3(0, 0.12, 0), 0.02, 0.025, 0.26, green_dark, Vector3(rad_to_deg(sin(a3) * 0.35), 0, rad_to_deg(-cos(a3) * 0.35)))
		MeshBuilder.sphere(_head, base3 + Vector3(cos(a3) * 0.09, 0.27, sin(a3) * 0.09), 0.065, MeshBuilder.mat(col.lightened(0.45), 1.1))
	for i4: int in range(4):
		var a4: float = TAU * float(i4) / 4.0 + 0.2
		MeshBuilder.sphere(_head, Vector3(cos(a4) * 0.13, 0.16, sin(a4) * 0.13), 0.07, MeshBuilder.mat(Color(1.0, 0.75, 0.3), 0.7))

	# Росток на время отрастания.
	_sprout = MeshBuilder.cone(self, Vector3(0, 0.3, 0), 0.18, 0.55, MeshBuilder.mat(Color(0.35, 0.8, 0.4)))
	_sprout.visible = false

	# Полоса прочности (показывается, когда цветок повреждён).
	_hp_root = Node3D.new()
	_hp_root.position = Vector3(0, 2.0, 0)
	_hp_root.visible = false
	add_child(_hp_root)
	MeshBuilder.box(_hp_root, Vector3.ZERO, Vector3(1.25, 0.16, 0.06), MeshBuilder.mat(Color(0, 0, 0, 0.55)))
	_hp_fg = MeshBuilder.box(_hp_root, Vector3.ZERO, Vector3(1.17, 0.1, 0.09), MeshBuilder.mat(Color(0.45, 0.95, 0.5), 0.4))


func is_alive() -> bool:
	return active and hp > 0


func take_hit(damage: int, _from_pos: Vector3) -> void:
	if not active:
		return
	hp -= damage
	_flash = 1.0
	_shake = 1.0
	orb_spawned.emit(global_position + Vector3(randf_range(-0.6, 0.6), 1.25, randf_range(-0.6, 0.6)), ptype)
	Sound.play_pop()
	if hp <= 0:
		_die()


func _die() -> void:
	active = false
	hp = 0
	var zone: Dictionary = GameData.ZONES[zone_index]
	var yield_count: int = int(zone["flower_yield"])
	for i: int in range(yield_count):
		var offset := Vector3(randf_range(-1.4, 1.4), randf_range(1.0, 1.7), randf_range(-1.4, 1.4))
		orb_spawned.emit(global_position + offset, ptype)
	# Иногда цветок роняет золотой токен (как токены пчёл в Bee Swarm).
	if randf() < 0.25:
		orb_spawned.emit(global_position + Vector3(0, 1.8, 0), "bonus")
	_respawn_timer = _total_respawn * randf_range(0.8, 1.3)
	flower_died.emit(self)


func _process(delta: float) -> void:
	_time += delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 4.0, 0.0)
	if _petal_mat != null:
		_petal_mat.emission_energy_multiplier = 0.45 + _flash * 1.5
	if _top != null:
		_top.rotation.z = sin(_time * 1.9 + _seed) * 0.07
		_top.rotation.x = cos(_time * 1.6 + _seed * 1.3) * 0.05
		var s: float = 1.0 + _shake * 0.16
		_top.scale = Vector3(s, 2.0 - s, s) if _shake > 0.02 else Vector3.ONE

	if not active:
		_respawn_timer -= delta
		var frac: float = clampf(1.0 - _respawn_timer / maxf(_total_respawn, 0.01), 0.05, 1.0)
		if _sprout != null:
			_sprout.visible = true
			_sprout.scale = Vector3(frac, frac, frac)
		if _respawn_timer <= 0.0:
			active = true
			hp = max_hp
			if _head != null:
				_head.visible = true
			if _sprout != null:
				_sprout.visible = false
			_shake = 0.6
	else:
		if _head != null:
			_head.visible = true

	# Полоса прочности повёрнута к камере.
	if _hp_root != null:
		var damaged: bool = active and hp < max_hp
		_hp_root.visible = damaged
		if damaged:
			var frac2: float = float(hp) / float(maxi(max_hp, 1))
			_hp_fg.scale = Vector3(maxf(frac2, 0.01), 1, 1)
			_hp_fg.position.x = -(1.0 - frac2) * 0.585
			_hp_fg.material_override = MeshBuilder.mat(Color(0.45, 0.95, 0.5), 0.4) if frac2 > 0.35 else MeshBuilder.mat(Color(1.0, 0.5, 0.3), 0.4)
			var cam: Camera3D = get_viewport().get_camera_3d()
			if cam != null:
				var to_cam: Vector3 = cam.global_position - _hp_root.global_position
				to_cam.y = 0.0
				if to_cam.length() > 0.1:
					_hp_root.look_at(_hp_root.global_position + to_cam.normalized(), Vector3.UP)
