extends CharacterBody3D

## Игрок-дайвер в 3D: блочный плывущий аквалангист (как на иконке),
## движение относительно поворота камеры, спринт, взмахи ластами и руками.

var touch_vector: Vector2 = Vector2.ZERO
var cam_yaw: float = 0.0
var slow_timer: float = 0.0

var _visual: Node3D
var _fin_l: MeshInstance3D
var _fin_r: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _arm_l_base_x: float = 0.0
var _arm_r_base_x: float = 0.0
var _slow_ring: MeshInstance3D
var _anim: float = 0.0
var _kick_phase: float = 0.0
var _moving_factor: float = 0.0


func _ready() -> void:
	add_to_group("player")
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.5
	cs.height = 1.8
	col.shape = cs
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

	# Тень-пятно на дне.
	MeshBuilder.sphere(self, Vector3(0, 0.06, 0), 0.6,
		MeshBuilder.mat(Color(0, 0, 0, 0.22)), Vector3(1.4, 0.12, 2.0))

	_visual = Node3D.new()
	_visual.position = Vector3(0, 1.15, 0)
	add_child(_visual)
	_build_diver()

	# Кольцо замедления от медузы.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 0.98
	torus.rings = 24
	torus.ring_segments = 8
	_slow_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.35, 0),
		MeshBuilder.mat(Color(0.75, 0.55, 1.0, 0.75), 0.8))
	_slow_ring.visible = false

	# Пузырьки из-под маски.
	var particles := CPUParticles3D.new()
	particles.amount = 12
	particles.lifetime = 1.6
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 25.0
	particles.gravity = Vector3(0, 2.5, 0)
	particles.initial_velocity_min = 0.4
	particles.initial_velocity_max = 1.1
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.3
	particles.color = Color(0.85, 0.95, 1.0, 0.7)
	var bubble_mesh := SphereMesh.new()
	bubble_mesh.radius = 0.07
	bubble_mesh.height = 0.14
	bubble_mesh.radial_segments = 8
	bubble_mesh.rings = 6
	bubble_mesh.material = MeshBuilder.mat(Color(0.85, 0.95, 1.0, 0.55))
	particles.draw_pass_1 = bubble_mesh
	particles.position = Vector3(0.25, 1.45, -0.8)
	add_child(particles)


func _build_diver() -> void:
	var teal := MeshBuilder.mat(Color(0.08, 0.55, 0.62))
	var teal_dark := MeshBuilder.mat(Color(0.06, 0.42, 0.5))
	var skin := MeshBuilder.mat(Color(0.98, 0.78, 0.58))
	var orange := MeshBuilder.mat(Color(1.0, 0.5, 0.15))
	var silver := MeshBuilder.mat(Color(0.78, 0.82, 0.86))
	var dark := MeshBuilder.mat(Color(0.16, 0.18, 0.22))
	var yellow := MeshBuilder.mat(Color(1.0, 0.78, 0.2))

	# Тело горизонтально (лицом к -Z), как плывущий аквалангист.
	MeshBuilder.capsule(_visual, Vector3(0, 0, 0.15), 0.42, 1.5, teal, Vector3(90, 0, 0))
	MeshBuilder.sphere(_visual, Vector3(0, 0, 0.62), 0.4, teal_dark, Vector3(1.0, 0.95, 1.0))
	# Жёлтый пояс.
	MeshBuilder.cyl(_visual, Vector3(0, 0, 0.45), 0.44, 0.44, 0.18, yellow, Vector3(90, 0, 0))

	# Ноги и ласты сзади (+Z).
	for side: float in [-1.0, 1.0]:
		MeshBuilder.capsule(_visual, Vector3(0.18 * side, -0.02, 1.0), 0.16, 0.95, teal_dark, Vector3(90, 0, 0))
	var fin_mesh_l := MeshBuilder.box(_visual, Vector3(-0.18, 0.04, 1.62), Vector3(0.24, 0.07, 0.62), orange)
	var fin_mesh_r := MeshBuilder.box(_visual, Vector3(0.18, 0.04, 1.62), Vector3(0.24, 0.07, 0.62), orange)
	_fin_l = fin_mesh_l
	_fin_r = fin_mesh_r

	# Руки по бокам (взмахи в _process).
	_arm_l = MeshBuilder.capsule(_visual, Vector3(-0.58, -0.05, -0.3), 0.15, 0.9, teal, Vector3(65, 0, 25))
	_arm_r = MeshBuilder.capsule(_visual, Vector3(0.58, -0.05, -0.3), 0.15, 0.9, teal, Vector3(65, 0, -25))
	_arm_l_base_x = _arm_l.rotation.x
	_arm_r_base_x = _arm_r.rotation.x
	MeshBuilder.sphere(_visual, Vector3(-0.8, -0.2, -0.62), 0.17, skin)
	MeshBuilder.sphere(_visual, Vector3(0.8, -0.2, -0.62), 0.17, skin)

	# Баллон на спине (сверху, +Y) и вентиль.
	MeshBuilder.capsule(_visual, Vector3(0, 0.44, 0.18), 0.24, 1.05, silver, Vector3(90, 0, 0))
	MeshBuilder.cyl(_visual, Vector3(0, 0.44, 0.32), 0.26, 0.26, 0.12, dark, Vector3(90, 0, 0))
	MeshBuilder.sphere(_visual, Vector3(0, 0.5, -0.38), 0.09, orange)

	# Голова, маска, трубка и регулятор.
	MeshBuilder.sphere(_visual, Vector3(0, 0.1, -0.88), 0.37, skin)
	MeshBuilder.box(_visual, Vector3(0, 0.16, -1.16), Vector3(0.58, 0.24, 0.18), MeshBuilder.mat(Color(0.1, 0.32, 0.68)))
	MeshBuilder.box(_visual, Vector3(0, 0.16, -1.26), Vector3(0.48, 0.16, 0.05), MeshBuilder.mat(Color(0.55, 0.9, 1.0), 0.5))
	MeshBuilder.cyl(_visual, Vector3(0, -0.1, -1.05), 0.09, 0.09, 0.22, dark, Vector3(90, 0, 0))
	MeshBuilder.cyl(_visual, Vector3(0.36, 0.38, -0.92), 0.05, 0.05, 0.55, yellow, Vector3(0, 0, -12))

	# Грудной фонарик.
	MeshBuilder.sphere(_visual, Vector3(0, -0.3, -0.4), 0.1, MeshBuilder.mat(Color(1.0, 0.95, 0.7), 1.6))


func apply_slow(duration: float) -> void:
	slow_timer = maxf(slow_timer, duration)


func collect_point() -> Vector3:
	return global_position + Vector3(0, 1.3, 0)


func _physics_process(delta: float) -> void:
	if slow_timer > 0.0:
		slow_timer -= delta

	var iv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		iv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		iv.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		iv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		iv.y += 1.0
	if iv == Vector2.ZERO and touch_vector != Vector2.ZERO:
		iv = touch_vector
	if iv.length() > 1.0:
		iv = iv.normalized()

	var sprint: bool = Input.is_physical_key_pressed(KEY_SHIFT)
	if touch_vector.length() > 0.92:
		sprint = true

	var speed: float = 17.0 * GameState.fin_mult()
	if sprint:
		speed *= 1.35
	if slow_timer > 0.0:
		speed *= 0.45

	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var move: Vector3 = right * iv.x + fwd * (-iv.y)
	if move.length() > 1.0:
		move = move.normalized()

	velocity = move * speed
	move_and_slide()
	position.x = clampf(position.x, 5.0, 1095.0)
	position.z = clampf(position.z, -88.0, 88.0)
	position.y = 0.0

	var moving: bool = move.length() > 0.05
	_moving_factor = lerpf(_moving_factor, 1.0 if moving else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if moving:
		var target_yaw: float = atan2(-move.x, -move.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))


func _process(delta: float) -> void:
	_anim += delta
	_kick_phase += delta * (2.5 + 9.0 * _moving_factor)
	var kick: float = sin(_kick_phase)
	_fin_l.rotation.x = kick * 0.55 * _moving_factor
	_fin_r.rotation.x = -kick * 0.55 * _moving_factor
	_arm_l.rotation.x = _arm_l_base_x + kick * 0.45 * _moving_factor
	_arm_r.rotation.x = _arm_r_base_x - kick * 0.45 * _moving_factor
	_visual.position.y = 1.15 + sin(_anim * 2.2) * 0.07
	_visual.rotation.x = sin(_kick_phase * 0.5) * 0.06 * _moving_factor
	if _slow_ring != null:
		_slow_ring.visible = slow_timer > 0.0
		if _slow_ring.visible:
			_slow_ring.rotation.y += delta * 2.5
