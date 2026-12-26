extends Node3D

## NPC-обитатель океана в 3D, собранный из примитивов: черепаха, осьминог,
## краб, рыба-фонарь и креветка. Имя — Label3D, значок «!» / «?» сверху.

var npc_id: String = "turtle"
var display_name: String = ""

var _time: float = 0.0
var _mark: Label3D
var _parts: Array[Node3D] = []


func setup(p_id: String, p_pos: Vector3) -> void:
	npc_id = p_id
	global_position = p_pos
	var info: Dictionary = GameData.NPC_INFO.get(p_id, {})
	display_name = String(info.get("name", p_id))
	_build()
	MeshBuilder.label3d(self, display_name, Vector3(0, 3.6, 0), 64, Color.WHITE)
	_mark = MeshBuilder.label3d(self, "!", Vector3(0, 4.5, 0), 110, Color(1.0, 0.85, 0.2))
	_refresh_mark()


func _ready() -> void:
	add_to_group("npcs")
	GameState.quest_changed.connect(_refresh_mark)


func _refresh_mark() -> void:
	if _mark == null:
		return
	if GameState.quest_is_from(npc_id):
		if GameState.quest_can_complete():
			_mark.text = "?"
			_mark.modulate = Color(0.5, 1.0, 0.55)
		else:
			_mark.text = "…"
			_mark.modulate = Color(0.85, 0.9, 1.0)
	else:
		_mark.text = "!"
		_mark.modulate = Color(1.0, 0.85, 0.2)


func _process(delta: float) -> void:
	_time += delta
	for i: int in range(_parts.size()):
		var part: Node3D = _parts[i]
		part.position.y = 0.08 * sin(_time * 2.0 + float(i) * 1.3)
	if _mark != null:
		_mark.position.y = 4.5 + sin(_time * 3.0) * 0.16


func _build() -> void:
	match npc_id:
		"octopus":
			_build_octopus()
		"crab":
			_build_crab()
		"angler":
			_build_angler()
		"shrimp":
			_build_shrimp()
		_:
			_build_turtle()


func _eyes(parent: Node, pos: Vector3, spread: float, r: float = 0.13) -> void:
	var white := MeshBuilder.mat(Color.WHITE)
	var pupil := MeshBuilder.mat(Color(0.08, 0.06, 0.1))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(parent, pos + Vector3(spread * side, 0, 0), r, white)
		MeshBuilder.sphere(parent, pos + Vector3(spread * side, 0.02, -r * 0.75), r * 0.55, pupil)


func _build_turtle() -> void:
	var root := Node3D.new()
	add_child(root)
	_parts.append(root)
	var shell := MeshBuilder.mat(Color(0.25, 0.55, 0.3))
	var shell_top := MeshBuilder.mat(Color(0.34, 0.66, 0.36))
	var skin := MeshBuilder.mat(Color(0.45, 0.76, 0.44))
	MeshBuilder.sphere(root, Vector3(0, 0.75, 0), 1.05, shell, Vector3(1.35, 0.8, 1.5))
	MeshBuilder.sphere(root, Vector3(0, 1.15, 0), 0.72, shell_top, Vector3(1.25, 0.7, 1.4))
	for i: int in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.4
		MeshBuilder.sphere(root, Vector3(cos(a) * 0.62, 1.32, sin(a) * 0.72), 0.17, shell_top)
	# Голова спереди (-Z), глаза смотрят на игрока.
	MeshBuilder.sphere(root, Vector3(0, 0.95, -1.55), 0.44, skin)
	_eyes(root, Vector3(0, 1.05, -1.9), 0.18, 0.11)
	# Ласты.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.8, 0.85]:
			MeshBuilder.box(root, Vector3(1.35 * sx, 0.35, sz), Vector3(0.7, 0.14, 0.45), skin, Vector3(0, 25.0 * sx, 0))
	MeshBuilder.cone(root, Vector3(0, 0.7, 1.65), 0.22, 0.5, skin, Vector3(-65, 0, 0))


func _build_octopus() -> void:
	var root := Node3D.new()
	add_child(root)
	_parts.append(root)
	var purple := MeshBuilder.mat(Color(0.68, 0.42, 0.95))
	var purple_light := MeshBuilder.mat(Color(0.8, 0.56, 1.0))
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + 0.3
		var tip := Vector3(cos(a) * 1.05, 0.35, sin(a) * 1.05)
		MeshBuilder.cyl(root, Vector3(cos(a) * 0.72, 0.62, sin(a) * 0.72), 0.1, 0.19, 1.15, purple,
			Vector3(rad_to_deg(sin(a) * 0.55), 0, rad_to_deg(-cos(a) * 0.55)))
		MeshBuilder.sphere(root, tip, 0.16, purple_light)
	MeshBuilder.sphere(root, Vector3(0, 1.55, 0), 1.0, purple, Vector3(1.0, 1.05, 1.0))
	MeshBuilder.sphere(root, Vector3(0.35, 2.15, 0.2), 0.42, purple_light)
	_eyes(root, Vector3(0, 1.62, -0.92), 0.34, 0.17)


func _build_crab() -> void:
	var root := Node3D.new()
	add_child(root)
	_parts.append(root)
	var red := MeshBuilder.mat(Color(0.95, 0.4, 0.28))
	var red_dark := MeshBuilder.mat(Color(0.82, 0.28, 0.2))
	MeshBuilder.sphere(root, Vector3(0, 0.85, 0), 0.95, red, Vector3(1.55, 0.78, 1.15))
	# Ноги.
	for side: float in [-1.0, 1.0]:
		for i: int in range(3):
			var zz: float = -0.55 + float(i) * 0.55
			MeshBuilder.cyl(root, Vector3(1.55 * side, 0.4, zz), 0.06, 0.09, 1.15, red_dark,
				Vector3(0, 0, 52.0 * side))
	# Клешни спереди.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.cyl(root, Vector3(1.35 * side, 1.05, -0.85), 0.14, 0.18, 0.9, red_dark, Vector3(65, 0, 28.0 * side))
		MeshBuilder.sphere(root, Vector3(1.65 * side, 1.35, -1.3), 0.46, red)
		MeshBuilder.cone(root, Vector3(1.8 * side, 1.75, -1.35), 0.18, 0.5, red_dark, Vector3(-35, 0, 25.0 * side))
	# Глаза на стебельках.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.cyl(root, Vector3(0.32 * side, 1.65, -0.75), 0.05, 0.06, 0.55, red_dark, Vector3(-12, 0, 10.0 * side))
		MeshBuilder.sphere(root, Vector3(0.38 * side, 1.95, -0.82), 0.17, MeshBuilder.mat(Color.WHITE))
		MeshBuilder.sphere(root, Vector3(0.38 * side, 1.97, -0.95), 0.09, MeshBuilder.mat(Color(0.08, 0.05, 0.05)))


func _build_angler() -> void:
	var root := Node3D.new()
	add_child(root)
	_parts.append(root)
	var dark := MeshBuilder.mat(Color(0.16, 0.2, 0.34))
	var belly := MeshBuilder.mat(Color(0.24, 0.3, 0.46))
	MeshBuilder.sphere(root, Vector3(0, 1.25, 0), 1.05, dark, Vector3(1.1, 0.95, 1.25))
	MeshBuilder.sphere(root, Vector3(0, 0.95, -0.35), 0.78, belly, Vector3(0.95, 0.75, 1.0))
	# Пасть с зубами.
	for i: int in range(5):
		var xx: float = -0.44 + float(i) * 0.22
		MeshBuilder.cone(root, Vector3(xx, 0.95, -1.12), 0.07, 0.22, MeshBuilder.mat(Color.WHITE), Vector3(180, 0, 0))
	# Светящиеся глаза.
	var glow := MeshBuilder.mat(Color(0.55, 0.95, 1.0), 1.4)
	MeshBuilder.sphere(root, Vector3(-0.36, 1.55, -0.95), 0.13, glow)
	MeshBuilder.sphere(root, Vector3(0.36, 1.55, -0.95), 0.13, glow)
	# Антенна с фонариком.
	var ant := MeshBuilder.mat(Color(0.3, 0.4, 0.6))
	MeshBuilder.cyl(root, Vector3(0.3, 2.35, -0.5), 0.05, 0.07, 1.1, ant, Vector3(38, 0, -22))
	MeshBuilder.cyl(root, Vector3(0.62, 2.85, -0.95), 0.04, 0.05, 0.8, ant, Vector3(75, 0, -55))
	var bulb_pos := Vector3(0.95, 2.95, -1.3)
	MeshBuilder.sphere(root, bulb_pos, 0.22, MeshBuilder.mat(Color(1.0, 0.95, 0.6), 2.0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.6)
	lamp.light_energy = 1.4
	lamp.omni_range = 10.0
	lamp.position = bulb_pos
	root.add_child(lamp)
	# Хвост и плавники.
	MeshBuilder.cone(root, Vector3(0, 1.25, 1.45), 0.5, 0.9, dark, Vector3(-90, 0, 0))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.box(root, Vector3(1.15 * side, 1.05, 0.25), Vector3(0.55, 0.08, 0.5), belly, Vector3(0, 0, 24.0 * side))


func _build_shrimp() -> void:
	var root := Node3D.new()
	add_child(root)
	_parts.append(root)
	var orange := MeshBuilder.mat(Color(1.0, 0.6, 0.38))
	var orange_dark := MeshBuilder.mat(Color(0.95, 0.48, 0.3))
	# Дуга из сегментов тела от головы назад-вверх.
	for i: int in range(5):
		var f: float = float(i) / 4.0
		var pos := Vector3(0, 0.75 + sin(f * PI * 0.75) * 0.85, -0.9 + f * 1.9)
		var r: float = lerpf(0.62, 0.3, f)
		MeshBuilder.sphere(root, pos, r, orange if i % 2 == 0 else orange_dark, Vector3(0.85, 0.9, 1.1))
	# Хвостовой веер.
	MeshBuilder.cone(root, Vector3(0, 1.62, 1.35), 0.42, 0.7, orange_dark, Vector3(-115, 0, 0))
	# Голова и очки вулканолога.
	MeshBuilder.sphere(root, Vector3(0, 0.72, -1.05), 0.55, orange)
	MeshBuilder.box(root, Vector3(0, 0.82, -1.5), Vector3(0.85, 0.3, 0.18), MeshBuilder.mat(Color(0.14, 0.14, 0.18)))
	MeshBuilder.sphere(root, Vector3(-0.2, 0.82, -1.6), 0.09, MeshBuilder.mat(Color(1.0, 0.75, 0.35), 0.8))
	MeshBuilder.sphere(root, Vector3(0.2, 0.82, -1.6), 0.09, MeshBuilder.mat(Color(1.0, 0.75, 0.35), 0.8))
	# Усики.
	var sway_mat := MeshBuilder.mat(Color(1.0, 0.66, 0.45))
	MeshBuilder.cyl(root, Vector3(-0.35, 1.35, -1.5), 0.03, 0.05, 1.5, sway_mat, Vector3(52, 0, 24))
	MeshBuilder.cyl(root, Vector3(0.2, 1.45, -1.55), 0.03, 0.05, 1.7, sway_mat, Vector3(58, 0, -14))
	# Ножки.
	for i: int in range(3):
		for side: float in [-1.0, 1.0]:
			MeshBuilder.cyl(root, Vector3(0.42 * side, 0.3, -0.5 + float(i) * 0.45), 0.05, 0.06, 0.65, orange_dark,
				Vector3(0, 0, 38.0 * side))
