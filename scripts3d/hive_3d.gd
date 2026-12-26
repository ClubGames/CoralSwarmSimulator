extends Node3D

## «Ракушечный улей» — база игрока и аналог улья из Bee Swarm:
## здесь живут рыбки-помощники (ячейки на фасаде загораются по мере
## покупки) и автоматически конвертируется планктон в ракушки.

signal converted(units: int, shells_gained: int)

var player = null
var convert_range: float = 9.0

var _timer: float = 0.0
var _time: float = 0.0
var _ring: MeshInstance3D
var _pearl: MeshInstance3D
var _cell_inners: Array[MeshInstance3D] = []


func _ready() -> void:
	_build()


func _build() -> void:
	var pink := MeshBuilder.mat(Color(0.98, 0.62, 0.66))
	var pink_light := MeshBuilder.mat(Color(1.0, 0.74, 0.76))
	var cream := MeshBuilder.mat(Color(1.0, 0.9, 0.78))
	var rock := MeshBuilder.mat(Color(0.44, 0.42, 0.48))

	# Скала-основание.
	MeshBuilder.cyl(self, Vector3(0, 0.4, 0), 3.6, 4.5, 0.8, rock)
	# Главный купол-раковина.
	MeshBuilder.sphere(self, Vector3(0, 2.1, -0.4), 2.3, pink, Vector3(1.15, 1.0, 1.25))
	MeshBuilder.sphere(self, Vector3(0, 2.5, -0.9), 1.7, pink_light, Vector3(1.1, 0.95, 1.15))
	# Спираль на макушке: уменьшающиеся шарики по дуге.
	for i: int in range(5):
		var f: float = float(i) / 4.0
		var a: float = -0.6 + f * 2.4
		var rr: float = lerpf(1.05, 0.32, f)
		MeshBuilder.sphere(self, Vector3(sin(a) * 1.15, 3.9 - f * 0.85, -1.7 - cos(a) * 0.4), rr, cream, Vector3(1, 0.9, 1))
	# Рёбра веером по куполу.
	for i2: int in range(5):
		var a2: float = -0.75 + float(i2) * 0.38
		MeshBuilder.box(self, Vector3(sin(a2) * 2.45, 2.2, 0.55 - cos(a2) * 0.5), Vector3(0.18, 2.6, 0.9), pink_light, Vector3(0, rad_to_deg(-a2), rad_to_deg(-a2 * 0.4)))
	# Дымоход с пузырьками.
	MeshBuilder.cyl(self, Vector3(-1.9, 3.6, -1.2), 0.32, 0.42, 1.6, cream, Vector3(0, 0, 14))
	MeshBuilder.sphere(self, Vector3(-2.15, 4.45, -1.2), 0.42, pink_light)

	# Фасад с ячейками улья (3 ряда × 5).
	MeshBuilder.box(self, Vector3(0, 2.45, 2.05), Vector3(4.9, 2.5, 0.35), cream)
	var cell_outer := MeshBuilder.mat(Color(0.35, 0.3, 0.38))
	for row: int in range(3):
		for col_i: int in range(5):
			var cx: float = -1.8 + float(col_i) * 0.9
			var cy: float = 1.75 + float(row) * 0.72
			var outer := CylinderMesh.new()
			outer.top_radius = 0.36
			outer.bottom_radius = 0.36
			outer.height = 0.22
			outer.radial_segments = 6
			MeshBuilder.add_mesh(self, outer, Vector3(cx, cy, 2.26), cell_outer, Vector3(90, 0, 0))
			var inner := CylinderMesh.new()
			inner.top_radius = 0.27
			inner.bottom_radius = 0.27
			inner.height = 0.3
			inner.radial_segments = 6
			var inner_mi := MeshBuilder.add_mesh(self, inner, Vector3(cx, cy, 2.28),
				MeshBuilder.mat(Color(0.45, 0.9, 1.0), 0.9), Vector3(90, 0, 0))
			_cell_inners.append(inner_mi)
	# Арка-вход ниже фасада.
	MeshBuilder.box(self, Vector3(-1.35, 0.85, 2.15), Vector3(0.5, 1.7, 0.5), pink)
	MeshBuilder.box(self, Vector3(1.35, 0.85, 2.15), Vector3(0.5, 1.7, 0.5), pink)
	MeshBuilder.box(self, Vector3(0, 1.85, 2.15), Vector3(3.2, 0.5, 0.55), pink_light)
	MeshBuilder.box(self, Vector3(0, 0.95, 2.18), Vector3(2.2, 1.7, 0.3), MeshBuilder.mat(Color(0.14, 0.12, 0.22)))
	# Жемчужина на крыше.
	_pearl = MeshBuilder.sphere(self, Vector3(0, 4.75, -0.9), 0.62, MeshBuilder.mat(Color(1.0, 0.97, 0.92), 0.6))

	MeshBuilder.label3d(self, "Ракушечный\nулей", Vector3(0, 6.1, 0), 84, Color(1.0, 0.9, 0.55))

	var torus := TorusMesh.new()
	torus.inner_radius = convert_range - 0.18
	torus.outer_radius = convert_range + 0.18
	torus.rings = 48
	torus.ring_segments = 8
	_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.12, 0),
		MeshBuilder.mat(Color(1.0, 0.85, 0.4, 0.0), 0.8))
	_ring.visible = false

	var particles := CPUParticles3D.new()
	particles.amount = 18
	particles.lifetime = 2.4
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 30.0
	particles.gravity = Vector3(0, 0.8, 0)
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 1.3
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.3
	particles.color = Color(1.0, 0.9, 0.6, 0.85)
	var spark := SphereMesh.new()
	spark.radius = 0.07
	spark.height = 0.14
	spark.radial_segments = 6
	spark.rings = 4
	spark.material = MeshBuilder.mat(Color(1.0, 0.9, 0.6), 1.6)
	particles.mesh = spark
	particles.position = Vector3(-2.0, 4.6, -1.2)
	add_child(particles)
	refresh_cells(GameState.helper_count, GameState.helper_count, GameState.golden_helper_count)


func refresh_cells(total: int, normal_count: int, _golden_count: int) -> void:
	for i: int in range(_cell_inners.size()):
		var cell: MeshInstance3D = _cell_inners[i]
		cell.visible = i < total
		if i < total:
			var col: Color = Color(1.0, 0.8, 0.25) if i >= normal_count else Color(0.45, 0.9, 1.0)
			cell.material_override = MeshBuilder.mat(col, 1.1)


func _process(delta: float) -> void:
	_time += delta
	if _pearl != null:
		var s: float = 1.0 + sin(_time * 2.5) * 0.05
		_pearl.scale = Vector3.ONE * s
	var active_now: bool = false
	if player != null and is_instance_valid(player):
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= convert_range and GameState.plankton_total() > 0:
			active_now = true
			_timer += delta
			var rate: float = 6.0 + float(GameState.tool_tier) * 4.0
			var interval: float = 1.0 / rate
			while _timer >= interval:
				_timer -= interval
				var result: Array = GameState.convert_plankton(1)
				if int(result[0]) > 0:
					converted.emit(1, int(result[1]))
					GameState.add_xp(1)
		else:
			_timer = 0.0
	if _ring != null:
		_ring.visible = active_now
		if active_now:
			var alpha: float = 0.45 + 0.2 * sin(_time * 5.0)
			_ring.material_override = MeshBuilder.mat(Color(1.0, 0.85, 0.4, alpha), 0.8)
