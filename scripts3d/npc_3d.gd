extends Node3D
## NPC в 3D: переработанные модели — черепаха с многослойным панцирем,
## осьминог с щупальцами, краб с клешнями, фонарщик с фонарём, креветка.

signal interacted(npc_id: String)

const NAMES := {
	"turtle": "Тёща Черепаха",
	"octopus": "Доктор Осьминог",
	"crab": "Капитан Краб",
	"angler": "Фонарщик",
	"shrimp": "Шустрик-Креветка",
}

var npc_id: String = "turtle":
	set(v):
		npc_id = v
		_apply_name()

var player = null
var interact_range: float = 5.5
var is_near: bool = false

var _time: float = 0.0
var _body: Dictionary = {}
var _label: Label3D = null
var _ring: MeshInstance3D
var _exclaim: Node3D
var _question: Node3D


func _ready() -> void:
	add_to_group("npcs")
	_build(npc_id)


func _apply_name() -> void:
	if _label != null:
		_label.text = NAMES.get(npc_id, npc_id)


func _build(id: String) -> void:
	match id:
		"turtle": _build_turtle()
		"octopus": _build_octopus()
		"crab": _build_crab()
		"angler": _build_angler()
		"shrimp": _build_shrimp()
		_: _build_turtle()
	_label = MeshBuilder.label3d(self, NAMES.get(id, id), Vector3(0, 4.1, 0), 64, Color.WHITE)
	var torus := TorusMesh.new()
	torus.inner_radius = interact_range - 0.22
	torus.outer_radius = interact_range + 0.22
	torus.rings = 48
	torus.ring_segments = 8
	_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.12, 0),
		MeshBuilder.mat(Color(1.0, 0.85, 0.4, 0.0), 0.6))
	_ring.visible = false
	_exclaim = _make_marker("!", Color(1.0, 0.85, 0.2), Vector3(0.9, 3.4, 0))
	_question = _make_marker("?", Color(0.5, 0.9, 1.0), Vector3(-0.9, 3.4, 0))


func _make_marker(ch: String, col: Color, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	MeshBuilder.label3d(root, ch, Vector3.ZERO, 110, col)
	MeshBuilder.sphere(root, Vector3(0, -0.55, 0), 0.09, MeshBuilder.mat(Color.WHITE, 0.8))
	return root


func _build_turtle() -> void:
	var green := MeshBuilder.mat(Color(0.35, 0.62, 0.35))
	var green_dark := MeshBuilder.mat(Color(0.22, 0.45, 0.24))
	var shell_mat := MeshBuilder.mat(Color(0.45, 0.32, 0.18), 0.3)
	var shell_side := MeshBuilder.mat(Color(0.62, 0.45, 0.26), 0.3)
	var cream := MeshBuilder.mat(Color(0.9, 0.85, 0.65))
	# Панцирь: нижний щит и купол с рёбрами.
	MeshBuilder.cyl(self, Vector3(0, 0.85, 0), 1.35, 1.0, 0.5, cream)
	MeshBuilder.sphere(self, Vector3(0, 1.05, 0), 1.3, shell_mat, Vector3(1.0, 0.72, 1.1))
	for i: int in range(3):
		var f: float = float(i) - 1.0
		MeshBuilder.box(self, Vector3(f * 0.85, 1.75, 0), Vector3(0.55, 0.16, 1.7), shell_side, Vector3(0, 0, rad_to_deg(f * 0.35)))
	for i2: int in range(4):
		var f2: float = float(i2) - 1.5
		MeshBuilder.box(self, Vector3(0, 1.8, f2 * 0.6), Vector3(1.9, 0.16, 0.42), shell_side, Vector3(rad_to_deg(f2 * 0.3), 0, 0))
	# Голова с шеей, глазами с веками и улыбкой.
	MeshBuilder.cyl(self, Vector3(0, 1.0, -1.25), 0.32, 0.38, 0.7, green, Vector3(65, 0, 0))
	_body["head"] = MeshBuilder.sphere(self, Vector3(0, 1.25, -1.75), 0.55, green)
	var eye_mat := MeshBuilder.mat(Color(0.08, 0.1, 0.08))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(self, Vector3(0.24 * side, 1.4, -2.18), 0.1, eye_mat)
		MeshBuilder.sphere(self, Vector3(0.24 * side - 0.03, 1.45, -2.26), 0.035, MeshBuilder.mat(Color.WHITE, 0.8))
		MeshBuilder.box(self, Vector3(0.24 * side, 1.56, -2.2), Vector3(0.24, 0.08, 0.12), green_dark, Vector3(0, 0, 18.0 * side))
	MeshBuilder.box(self, Vector3(0, 1.08, -2.26), Vector3(0.4, 0.06, 0.05), MeshBuilder.mat(Color(0.25, 0.2, 0.15)), Vector3(0, 0, 5))
	MeshBuilder.sphere(self, Vector3(0.3, 1.12, -2.2), 0.08, MeshBuilder.mat(Color(0.95, 0.6, 0.55), 0.4))
	# Ласты-ноги.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.box(self, Vector3(0.95 * side, 0.55, -0.7), Vector3(0.5, 0.6, 0.8), green, Vector3(0, 25.0 * side, 0))
		MeshBuilder.box(self, Vector3(0.95 * side, 0.5, 0.75), Vector3(0.5, 0.55, 0.75), green_dark, Vector3(0, -20.0 * side, 0))


func _build_octopus() -> void:
	var purple := MeshBuilder.mat(Color(0.62, 0.42, 0.85))
	var purple_dark := MeshBuilder.mat(Color(0.48, 0.3, 0.7))
	_body["head"] = MeshBuilder.sphere(self, Vector3(0, 2.1, 0), 1.0, purple, Vector3(1.0, 1.15, 1.0))
	MeshBuilder.sphere(self, Vector3(0, 2.55, 0), 0.85, purple, Vector3(1.0, 0.9, 1.0))
	MeshBuilder.sphere(self, Vector3(0, 1.55, -0.55), 0.8, purple)
	# Пятна присосок и узоры на голове.
	for i: int in range(3):
		var a: float = TAU * float(i) / 3.0 + 0.4
		MeshBuilder.sphere(self, Vector3(cos(a) * 0.7, 2.75 + sin(a) * 0.25, sin(a) * 0.7 - 0.2), 0.13, MeshBuilder.mat(Color(0.75, 0.6, 0.95), 0.4))
	# Глаза: белок, радужка, зрачок и блик.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(self, Vector3(0.45 * side, 2.25, -0.85), 0.24, MeshBuilder.mat(Color.WHITE, 0.5))
		MeshBuilder.sphere(self, Vector3(0.45 * side, 2.25, -1.04), 0.13, MeshBuilder.mat(Color(0.2, 0.12, 0.45), 0.6))
		MeshBuilder.sphere(self, Vector3(0.45 * side, 2.25, -1.13), 0.07, MeshBuilder.mat(Color(0.05, 0.05, 0.1)))
		MeshBuilder.sphere(self, Vector3(0.45 * side - 0.04, 2.32, -1.16), 0.03, MeshBuilder.mat(Color.WHITE, 1.0))
	# Брови, рот, румянец, очки.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.box(self, Vector3(0.45 * side, 2.56, -0.92), Vector3(0.36, 0.08, 0.1), purple_dark, Vector3(0, 0, -16.0 * side))
		MeshBuilder.sphere(self, Vector3(0.62 * side, 1.95, -0.9), 0.12, MeshBuilder.mat(Color(0.9, 0.5, 0.6), 0.4))
	MeshBuilder.box(self, Vector3(0, 1.85, -1.15), Vector3(0.3, 0.06, 0.05), MeshBuilder.mat(Color(0.2, 0.1, 0.3)), Vector3(0, 0, 4))
	var frame := MeshBuilder.mat(Color(0.12, 0.12, 0.16))
	for side: float in [-1.0, 1.0]:
		var lens := CylinderMesh.new()
		lens.top_radius = 0.34
		lens.bottom_radius = 0.34
		lens.height = 0.08
		lens.radial_segments = 16
		MeshBuilder.add_mesh(self, lens, Vector3(0.45 * side, 2.25, -1.1), frame, Vector3(90, 0, 0))
	MeshBuilder.box(self, Vector3(0, 2.3, -1.08), Vector3(0.3, 0.07, 0.07), frame)
	# Щупальца-пивоты с присосками, загибаются вверх.
	_body["tentacles"] = []
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a) * 0.75, 1.05, sin(a) * 0.75)
		add_child(pivot)
		MeshBuilder.capsule(pivot, Vector3(0, -0.35, 0), 0.16, 0.85, purple)
		MeshBuilder.capsule(pivot, Vector3(cos(a) * 0.14, -0.72, sin(a) * 0.14), 0.12, 0.6, purple_dark, Vector3(rad_to_deg(-sin(a) * 0.5), rad_to_deg(a), rad_to_deg(cos(a) * 0.5)))
		for j: int in range(2):
			MeshBuilder.sphere(pivot, Vector3(cos(a) * (0.18 + float(j) * 0.08), -0.55 - float(j) * 0.3, sin(a) * (0.18 + float(j) * 0.08)), 0.06, MeshBuilder.mat(Color(0.85, 0.75, 0.95)))
		(_body["tentacles"] as Array).append(pivot)


func _build_crab() -> void:
	var red := MeshBuilder.mat(Color(0.88, 0.32, 0.22))
	var red_dark := MeshBuilder.mat(Color(0.7, 0.22, 0.16))
	# Панцирь: купол + сегменты-сегменты сзади.
	MeshBuilder.sphere(self, Vector3(0, 1.0, 0), 1.15, red, Vector3(1.25, 0.72, 1.0))
	for i: int in range(3):
		MeshBuilder.box(self, Vector3(0, 1.45 - float(i) * 0.2, 0.35 + float(i) * 0.28), Vector3(1.7 - float(i) * 0.3, 0.18, 0.3), red_dark, Vector3(rad_to_deg(20.0 + float(i) * 12.0), 0, 0))
	# Глазные стебельки.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.cyl(self, Vector3(0.3 * side, 1.5, -0.95), 0.07, 0.09, 0.55, red_dark, Vector3(18, 0, -12.0 * side))
		MeshBuilder.sphere(self, Vector3(0.36 * side, 1.78, -1.08), 0.16, MeshBuilder.mat(Color.WHITE))
		MeshBuilder.sphere(self, Vector3(0.36 * side, 1.78, -1.2), 0.09, MeshBuilder.mat(Color(0.08, 0.08, 0.1)))
		MeshBuilder.sphere(self, Vector3(0.36 * side - 0.03, 1.83, -1.27), 0.03, MeshBuilder.mat(Color.WHITE, 1.0))
	# Усы и рот под глазами.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.cyl(self, Vector3(0.18 * side, 1.05, -1.15), 0.02, 0.03, 0.6, red_dark, Vector3(70, 0, -25.0 * side))
	MeshBuilder.box(self, Vector3(0, 0.92, -1.12), Vector3(0.55, 0.07, 0.06), MeshBuilder.mat(Color(0.3, 0.1, 0.08)), Vector3(0, 0, -6))
	# Клешни-пивоты.
	_body["claws"] = []
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(1.3 * side, 0.95, -0.6)
		add_child(pivot)
		MeshBuilder.capsule(pivot, Vector3(0.35 * side, -0.1, -0.25), 0.2, 0.85, red, Vector3(0, 30.0 * side, 0))
		var hand := Node3D.new()
		hand.position = Vector3(0.75 * side, -0.05, -0.55)
		pivot.add_child(hand)
		MeshBuilder.sphere(hand, Vector3.ZERO, 0.42, red_dark)
		MeshBuilder.cone(hand, Vector3(0.12 * side, 0.35, -0.25), 0.22, 0.7, red, Vector3(-35, 0, -18.0 * side))
		MeshBuilder.cone(hand, Vector3(0.3 * side, 0.05, -0.45), 0.18, 0.8, red, Vector3(-60, 0, -35.0 * side))
		(_body["claws"] as Array).append(pivot)
	# Ноги: по 3 с каждой стороны, сегментированные.
	for side: float in [-1.0, 1.0]:
		for i: int in range(3):
			var z: float = -0.55 + float(i) * 0.55
			MeshBuilder.capsule(self, Vector3(1.35 * side, 0.7, z), 0.11, 0.8, red_dark, Vector3(0, 0, 55.0 * side))
			MeshBuilder.capsule(self, Vector3(1.85 * side, 0.35, z + 0.1), 0.09, 0.7, red, Vector3(0, 0, -40.0 * side))


func _build_angler() -> void:
	var dark_blue := MeshBuilder.mat(Color(0.14, 0.22, 0.4))
	var fin_mat := MeshBuilder.mat(Color(0.2, 0.32, 0.55))
	# Тело-груша с головой.
	MeshBuilder.sphere(self, Vector3(0, 1.3, 0.1), 0.95, dark_blue, Vector3(1.0, 1.25, 1.0))
	MeshBuilder.sphere(self, Vector3(0, 2.15, -0.15), 0.72, dark_blue)
	# Брюшко со складкой.
	MeshBuilder.sphere(self, Vector3(0, 1.0, -0.55), 0.62, MeshBuilder.mat(Color(0.28, 0.4, 0.6)), Vector3(0.9, 1.1, 0.7))
	# Удочка-фонарь: стебель с изгибом и светящийся шарик.
	MeshBuilder.cyl(self, Vector3(0, 3.1, -0.35), 0.05, 0.07, 1.0, fin_mat, Vector3(-30, 0, 0))
	MeshBuilder.cyl(self, Vector3(0, 3.5, -0.75), 0.04, 0.05, 0.7, fin_mat, Vector3(-65, 0, 0))
	_body["bulb"] = MeshBuilder.sphere(self, Vector3(0, 3.55, -1.15), 0.26, MeshBuilder.mat(Color(0.65, 0.95, 1.0), 2.2))
	MeshBuilder.sphere(self, Vector3(0, 3.55, -1.15), 0.4, MeshBuilder.mat(Color(0.65, 0.95, 1.0, 0.35), 1.2))
	# Пасть с зубами, глаза, брови.
	MeshBuilder.box(self, Vector3(0, 1.92, -0.82), Vector3(0.75, 0.12, 0.18), MeshBuilder.mat(Color(0.2, 0.08, 0.12)))
	for i: int in range(5):
		var tx: float = -0.28 + float(i) * 0.14
		MeshBuilder.cone(self, Vector3(tx, 2.0, -0.86), 0.035, 0.16, MeshBuilder.mat(Color.WHITE), Vector3(180, 0, 0))
		if i % 2 == 0:
			MeshBuilder.cone(self, Vector3(tx, 1.84, -0.86), 0.03, 0.13, MeshBuilder.mat(Color.WHITE))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(self, Vector3(0.3 * side, 2.32, -0.72), 0.12, MeshBuilder.mat(Color(0.75, 0.95, 1.0), 0.8))
		MeshBuilder.sphere(self, Vector3(0.3 * side, 2.32, -0.82), 0.06, MeshBuilder.mat(Color(0.05, 0.08, 0.12)))
		MeshBuilder.box(self, Vector3(0.3 * side, 2.5, -0.7), Vector3(0.3, 0.07, 0.1), fin_mat, Vector3(0, 0, 14.0 * side))
	# Плавники и хвост.
	for side: float in [-1.0, 1.0]:
		MeshBuilder.box(self, Vector3(0.95 * side, 1.45, 0.2), Vector3(0.55, 0.08, 0.5), fin_mat, Vector3(0, -28.0 * side, 25.0 * side))
	MeshBuilder.cyl(self, Vector3(0, 0.55, 0.85), 0.18, 0.3, 0.8, fin_mat, Vector3(60, 0, 0))
	MeshBuilder.box(self, Vector3(0, 0.28, 1.3), Vector3(0.9, 0.08, 0.6), fin_mat, Vector3(0, 0, 0))
	MeshBuilder.cone(self, Vector3(0, 2.6, 0.45), 0.2, 0.55, fin_mat, Vector3(35, 0, 0))


func _build_shrimp() -> void:
	var orange := MeshBuilder.mat(Color(1.0, 0.55, 0.3))
	var orange_dark := MeshBuilder.mat(Color(0.9, 0.42, 0.22))
	var cream := MeshBuilder.mat(Color(1.0, 0.85, 0.65))
	# Изогнутое тело из сегментов, хвост веером на конце.
	for i: int in range(5):
		var f: float = float(i)
		var z: float = -0.5 + f * 0.38
		var y: float = 1.5 - f * f * 0.09
		var r: float = 0.52 - f * 0.07
		_body["seg%d" % i] = MeshBuilder.sphere(self, Vector3(0, y, z), r, orange if i % 2 == 0 else orange_dark, Vector3(0.9, 0.95, 1.0))
		_body["segb%d" % i] = y
	MeshBuilder.cone(self, Vector3(0, 0.95, 1.55), 0.2, 0.55, orange_dark, Vector3(70, 0, 0))
	for i2: int in range(3):
		var a2: float = -0.5 + float(i2) * 0.5
		MeshBuilder.box(self, Vector3(sin(a2) * 0.4, 0.9, 1.85), Vector3(0.06, 0.42, 0.5), orange, Vector3(-30, rad_to_deg(-a2), 0))
	# Голова с клювом.
	_body["head"] = MeshBuilder.sphere(self, Vector3(0, 1.65, -0.95), 0.5, orange)
	MeshBuilder.cone(self, Vector3(0, 1.55, -1.6), 0.16, 0.7, orange_dark, Vector3(-80, 0, 0))
	MeshBuilder.box(self, Vector3(0, 1.42, -1.3), Vector3(0.42, 0.06, 0.3), cream, Vector3(-12, 0, 0))
	# Глаза на стебельках, брови, усики-антенны.
	_body["antennae"] = []
	for side: float in [-1.0, 1.0]:
		MeshBuilder.cyl(self, Vector3(0.22 * side, 1.95, -1.15), 0.05, 0.07, 0.45, orange_dark, Vector3(20, 0, -18.0 * side))
		MeshBuilder.sphere(self, Vector3(0.3 * side, 2.16, -1.28), 0.15, MeshBuilder.mat(Color.WHITE))
		MeshBuilder.sphere(self, Vector3(0.3 * side, 2.16, -1.4), 0.085, MeshBuilder.mat(Color(0.08, 0.08, 0.1)))
		MeshBuilder.sphere(self, Vector3(0.3 * side - 0.03, 2.2, -1.46), 0.03, MeshBuilder.mat(Color.WHITE, 1.0))
		MeshBuilder.box(self, Vector3(0.3 * side, 2.34, -1.28), Vector3(0.26, 0.06, 0.1), orange_dark, Vector3(0, 0, 20.0 * side))
		var ant := Node3D.new()
		ant.position = Vector3(0.15 * side, 1.95, -1.25)
		add_child(ant)
		MeshBuilder.cyl(ant, Vector3(0.3 * side, 0.35, -0.55), 0.02, 0.03, 1.4, cream, Vector3(-35, 0, -55.0 * side))
		MeshBuilder.sphere(ant, Vector3(0.55 * side, 0.62, -1.12), 0.05, MeshBuilder.mat(Color(1.0, 0.8, 0.5), 0.8))
		(_body["antennae"] as Array).append(ant)
	# Маленькие ножки.
	for i3: int in range(3):
		for side: float in [-1.0, 1.0]:
			MeshBuilder.cyl(self, Vector3(0.4 * side, 1.15 - float(i3) * 0.12, -0.4 + float(i3) * 0.35), 0.045, 0.06, 0.6, orange_dark, Vector3(0, 0, 35.0 * side))


func _process(delta: float) -> void:
	_time += delta
	var near_now: bool = false
	if player != null and is_instance_valid(player):
		near_now = global_position.distance_to(player.global_position) <= interact_range
	is_near = near_now
	if _ring != null:
		_ring.visible = near_now
		if near_now:
			var alpha: float = 0.5 + 0.22 * sin(_time * 5.0)
			_ring.material_override = MeshBuilder.mat(Color(1.0, 0.85, 0.4, alpha), 0.6)
	if _exclaim != null:
		_exclaim.position.y = 3.4 + sin(_time * 3.0) * 0.18
		_exclaim.visible = not GameState.quest_is_from(npc_id) and not GameState.has_active_quest()
	if _question != null:
		_question.position.y = 3.4 + sin(_time * 3.0 + 1.0) * 0.18
		_question.visible = GameState.quest_is_from(npc_id)
	match npc_id:
		"turtle":
			var th = _body.get("head", null)
			if th != null:
				(th as MeshInstance3D).rotation.x = sin(_time * 1.4) * 0.13
		"octopus":
			var tents: Array = _body.get("tentacles", [])
			for i: int in range(tents.size()):
				(tents[i] as Node3D).rotation.x = sin(_time * 2.2 + float(i) * 1.1) * 0.16
		"crab":
			var claws: Array = _body.get("claws", [])
			for i3: int in range(claws.size()):
				(claws[i3] as Node3D).rotation.x = sin(_time * 2.8 + float(i3) * PI) * 0.18
		"shrimp":
			var ants: Array = _body.get("antennae", [])
			for i4: int in range(ants.size()):
				(ants[i4] as Node3D).rotation.z = sin(_time * 3.4 + float(i4) * 1.3) * 0.2
			for si: int in range(5):
				var seg = _body.get("seg%d" % si, null)
				var segb: float = float(_body.get("segb%d" % si, 1.5))
				if seg != null:
					(seg as MeshInstance3D).position.y = segb + sin(_time * 3.2 - float(si) * 0.9) * 0.09
		"angler":
			var bulb = _body.get("bulb", null)
			if bulb != null:
				(bulb as MeshInstance3D).scale = Vector3.ONE * (1.0 + sin(_time * 4.0) * 0.15)


func set_prompt_pending() -> void:
	pass


func get_prompt() -> String:
	if GameState.quest_is_from(npc_id):
		return "Поговорить с " + NAMES.get(npc_id, npc_id) + " [E]"
	return "Взять задание [E]"


func can_interact() -> bool:
	return is_near
