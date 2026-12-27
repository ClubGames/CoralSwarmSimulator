extends Node3D
## Стойка магазина в 3D: переработанная ракушка-лоток с веером ракушек,
## жемчужиной-маяком и вывеской. Такие стойки стоят в каждой зоне;
## магазин также открывается из любого места (кнопка HUD/Tab/G).

signal shop_requested

var interact_range: float = 6.5
var player = null
var label_node: Label3D = null
var is_near: bool = false

var _time: float = 0.0
var _pearl: MeshInstance3D
var _ring: MeshInstance3D
var _shells: Array[Node3D] = []


func _build() -> void:
	var cream := MeshBuilder.mat(Color(1.0, 0.93, 0.8))
	var pink := MeshBuilder.mat(Color(1.0, 0.7, 0.78))
	var pink_deep := MeshBuilder.mat(Color(0.95, 0.55, 0.65))

	# Стол из тёмного дерева.
	MeshBuilder.box(self, Vector3(0, 1.0, 0), Vector3(4.4, 0.2, 2.0), MeshBuilder.mat(Color(0.42, 0.28, 0.16)))
	for sx: float in [-1.9, 1.9]:
		for sz: float in [-0.8, 0.8]:
			MeshBuilder.box(self, Vector3(sx, 0.5, sz), Vector3(0.18, 1.0, 0.18), MeshBuilder.mat(Color(0.3, 0.2, 0.12)))
	# Навес-веер ракушек на двух стойках.
	MeshBuilder.cyl(self, Vector3(-2.0, 2.1, -0.7), 0.09, 0.11, 2.2, MeshBuilder.mat(Color(0.3, 0.2, 0.12)))
	MeshBuilder.cyl(self, Vector3(2.0, 2.1, -0.7), 0.09, 0.11, 2.2, MeshBuilder.mat(Color(0.3, 0.2, 0.12)))
	_shells.clear()
	for i: int in range(5):
		var a: float = -0.95 + float(i) * 0.475
		var shell_root := Node3D.new()
		shell_root.position = Vector3(0, 3.15, -0.8)
		shell_root.rotation.z = a
		add_child(shell_root)
		_shells.append(shell_root)
		for j: int in range(3):
			var rr: float = 0.55 + float(j) * 0.55
			MeshBuilder.cyl(shell_root, Vector3(0, rr, 0), 0.22 + float(j) * 0.06, 0.3 + float(j) * 0.05, 0.35, pink if j % 2 == 0 else cream, Vector3(90, 0, 0))
		MeshBuilder.sphere(shell_root, Vector3(0, 0.15, 0), 0.28, pink_deep)
	# Лоток: большая ракушка-чаша с жемчужиной и мелкими ракушками.
	MeshBuilder.cyl(self, Vector3(0, 1.35, -0.4), 1.15, 0.55, 0.5, pink)
	MeshBuilder.cyl(self, Vector3(0, 1.58, -0.4), 1.0, 1.0, 0.12, cream)
	var pearl_mat := MeshBuilder.mat(Color(1.0, 0.98, 0.93), 0.7)
	for i2: int in range(4):
		var a2: float = TAU * float(i2) / 4.0 + 0.5
		MeshBuilder.sphere(self, Vector3(cos(a2) * 0.62, 1.72, -0.4 + sin(a2) * 0.62), 0.2, pearl_mat)
	_pearl = MeshBuilder.sphere(self, Vector3(0, 1.95, -0.4), 0.42, MeshBuilder.mat(Color(1.0, 0.97, 0.92), 0.9))
	# Ящик с инструментом у стойки.
	MeshBuilder.box(self, Vector3(-1.6, 1.35, 0.5), Vector3(0.8, 0.5, 0.6), MeshBuilder.mat(Color(0.5, 0.34, 0.2)))
	MeshBuilder.cyl(self, Vector3(-1.6, 1.85, 0.5), 0.06, 0.06, 0.5, MeshBuilder.mat(Color(0.35, 0.22, 0.12)), Vector3(0, 0, 18))
	MeshBuilder.cyl(self, Vector3(-1.85, 1.7, 0.5), 0.14, 0.14, 0.3, MeshBuilder.mat(Color(0.75, 0.2, 0.2)), Vector3(90, 0, 0))

	# Кольцо взаимодействия.
	var torus := TorusMesh.new()
	torus.inner_radius = interact_range - 0.22
	torus.outer_radius = interact_range + 0.22
	torus.rings = 48
	torus.ring_segments = 8
	_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.12, 0),
		MeshBuilder.mat(Color(0.4, 0.9, 1.0, 0.0), 0.6))
	_ring.visible = false

	label_node = MeshBuilder.label3d(self, "Магазин", Vector3(0, 4.7, 0), 80, Color(1.0, 0.9, 0.55))
	# Подсветка и покачивание жемчужины.
	var beam := MeshBuilder.cyl(self, Vector3(0, 3.6, -0.4), 0.6, 0.9, 3.4, MeshBuilder.mat(Color(1.0, 0.95, 0.8, 0.14), 1.2))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	_time += delta
	if _pearl != null:
		_pearl.scale = Vector3.ONE * (1.0 + sin(_time * 3.0) * 0.07)
	for i: int in range(_shells.size()):
		_shells[i].rotation.x = sin(_time * 1.6 + float(i) * 0.8) * 0.08
	var near_now: bool = false
	if player != null and is_instance_valid(player):
		near_now = global_position.distance_to(player.global_position) > 0.0 and \
			global_position.distance_to(player.global_position) <= interact_range
	is_near = near_now
	if _ring != null:
		_ring.visible = near_now
		if near_now:
			var alpha: float = 0.5 + 0.22 * sin(_time * 5.0)
			_ring.material_override = MeshBuilder.mat(Color(0.4, 0.9, 1.0, alpha), 0.6)


func get_prompt() -> String:
	return "Открыть магазин [E]"


func can_interact() -> bool:
	return is_near
