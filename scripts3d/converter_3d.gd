extends Node3D

## Жемчужный конвертер в 3D («коралловый замок»): три башенки, пьедестал
## с светящейся жемчужиной, арка-вход и золотое кольцо зоны работы.

signal converted(units: int, shells_gained: int)

var player = null
var convert_range: float = 9.0

var _timer: float = 0.0
var _time: float = 0.0
var _ring: MeshInstance3D
var _pearl: MeshInstance3D


func _ready() -> void:
	_build()


func _build() -> void:
	var rock := MeshBuilder.mat(Color(0.44, 0.42, 0.48))
	var pink := MeshBuilder.mat(Color(1.0, 0.55, 0.62))
	var coral := MeshBuilder.mat(Color(1.0, 0.65, 0.45))
	var violet := MeshBuilder.mat(Color(0.95, 0.5, 0.75))

	# Скала-основание и пьедестал.
	MeshBuilder.cyl(self, Vector3(0, 0.4, 0), 3.4, 4.2, 0.8, rock)
	MeshBuilder.cyl(self, Vector3(0, 1.2, 0.4), 1.1, 1.5, 1.2, rock)
	# Башенки сзади (-Z... вход смотрит на +Z к игроку).
	_tower(Vector3(-2.4, 0, -1.6), 2.9, 0.85, Color(1.0, 0.55, 0.62))
	_tower(Vector3(0, 0, -2.2), 3.8, 1.05, Color(1.0, 0.65, 0.45))
	_tower(Vector3(2.4, 0, -1.6), 2.9, 0.85, Color(0.95, 0.5, 0.75))
	# Арка-вход спереди.
	MeshBuilder.box(self, Vector3(-1.5, 1.3, 1.9), Vector3(0.55, 2.6, 0.55), coral)
	MeshBuilder.box(self, Vector3(1.5, 1.3, 1.9), Vector3(0.55, 2.6, 0.55), coral)
	MeshBuilder.box(self, Vector3(0, 2.75, 1.9), Vector3(3.6, 0.6, 0.6), pink)
	# Жемчужина на пьедестале.
	_pearl = MeshBuilder.sphere(self, Vector3(0, 2.35, 0.3), 0.85, MeshBuilder.mat(Color(1.0, 0.97, 0.92), 0.55))
	MeshBuilder.sphere(self, Vector3(-0.3, 2.7, -0.05), 0.26, MeshBuilder.mat(Color.WHITE, 1.2))
	# Коралловые украшения.
	for i: int in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.5
		MeshBuilder.cone(self, Vector3(cos(a) * 3.4, 0.7, sin(a) * 3.4 + 0.5), 0.28, 0.9, violet if i % 2 == 0 else coral)

	MeshBuilder.label3d(self, "Жемчужный\nконвертер", Vector3(0, 5.6, 0), 80, Color(1.0, 0.9, 0.55))

	# Кольцо зоны конвертации.
	var torus := TorusMesh.new()
	torus.inner_radius = convert_range - 0.18
	torus.outer_radius = convert_range + 0.18
	torus.rings = 48
	torus.ring_segments = 8
	_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.12, 0),
		MeshBuilder.mat(Color(1.0, 0.85, 0.4, 0.0), 0.8))
	_ring.visible = false

	# Золотые искры над жемчужиной.
	var particles := CPUParticles3D.new()
	particles.amount = 20
	particles.lifetime = 2.2
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 35.0
	particles.gravity = Vector3(0, 0.6, 0)
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 1.2
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.3
	particles.color = Color(1.0, 0.88, 0.45, 0.9)
	var spark := SphereMesh.new()
	spark.radius = 0.06
	spark.height = 0.12
	spark.radial_segments = 6
	spark.rings = 4
	spark.material = MeshBuilder.mat(Color(1.0, 0.88, 0.45), 1.8)
	particles.mesh = spark
	particles.position = Vector3(0, 2.6, 0.3)
	add_child(particles)


func _tower(pos: Vector3, height: float, radius: float, col: Color) -> void:
	MeshBuilder.cyl(self, pos + Vector3(0, height * 0.5 + 0.7, 0), radius * 0.85, radius, height, MeshBuilder.mat(col))
	MeshBuilder.sphere(self, pos + Vector3(0, height + 0.7 + radius * 0.5, 0), radius * 1.05, MeshBuilder.mat(col))
	MeshBuilder.sphere(self, pos + Vector3(0, height + 0.7 + radius * 1.35, 0), radius * 0.42, MeshBuilder.mat(col.lightened(0.15)))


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
