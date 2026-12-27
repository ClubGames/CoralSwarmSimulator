extends CharacterBody3D

## Игрок-дайвер в 3D: детальный блочный аквалангист, плывущий лицом
## вперёд (-Z). Сегментированные руки-ноги с анимацией гребли, лицо
## за стеклом маски, баллон с вентилем и шлангом. Движение относительно
## поворота камеры, высота — по рельефу дна.

var touch_vector: Vector2 = Vector2.ZERO
var cam_yaw: float = 0.0
var slow_timer: float = 0.0
var _boost_timer: float = 0.0

var _visual: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _forearm_l: Node3D
var _forearm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _shin_l: Node3D
var _shin_r: Node3D
var _slow_ring: MeshInstance3D
var _anim: float = 0.0
var _kick_phase: float = 0.0
var _moving_factor: float = 0.0
var _fin_mat: StandardMaterial3D
var _tank_mi: MeshInstance3D
var _tool_root: Node3D
var _shown_tool_tier: int = -1
var _shown_bp_tier: int = -1
var _shown_fin_tier: int = -1
var _spot: SpotLight3D
var _wake: CPUParticles3D

const TANK_COLORS: Array[Color] = [
	Color(0.8, 0.84, 0.88), Color(0.62, 0.79, 0.95), Color(0.35, 0.83, 1.0), Color(0.2, 0.9, 0.82),
	Color(0.3, 0.6, 1.0), Color(1.0, 0.78, 0.28), Color(1.0, 0.55, 0.75), Color(0.72, 0.45, 1.0),
]
const FIN_COLORS: Array[Color] = [
	Color(1.0, 0.5, 0.15), Color(1.0, 0.78, 0.2), Color(0.95, 0.3, 0.25), Color(1.0, 0.5, 0.75),
	Color(0.65, 0.4, 0.95), Color(0.35, 0.85, 1.0), Color(1.0, 0.8, 0.3),
]


func _ready() -> void:
	add_to_group("player")
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.5
	cs.height = 1.9
	col.shape = cs
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

	# Тень-пятно на дне (ходит за дайвером по рельефу).
	MeshBuilder.sphere(self, Vector3(0, 0.05, 0), 0.6,
		MeshBuilder.mat(Color(0, 0, 0, 0.22)), Vector3(1.5, 0.12, 2.1))

	_visual = Node3D.new()
	_visual.position = Vector3(0, 1.15, 0)
	add_child(_visual)
	_build_diver()

	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.05
	torus.rings = 24
	torus.ring_segments = 8
	_slow_ring = MeshBuilder.add_mesh(self, torus, Vector3(0, 0.3, 0),
		MeshBuilder.mat(Color(0.75, 0.55, 1.0, 0.75), 0.8))
	_slow_ring.visible = false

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
	particles.mesh = bubble_mesh
	particles.position = Vector3(0.25, 1.45, -0.8)
	add_child(particles)

	# След пузырей за плывущим дайвером.
	var wake := CPUParticles3D.new()
	wake.amount = 26
	wake.lifetime = 1.1
	wake.direction = Vector3(0, 0.5, 1)
	wake.spread = 20.0
	wake.gravity = Vector3(0, 1.3, 0)
	wake.initial_velocity_min = 0.8
	wake.initial_velocity_max = 1.7
	wake.scale_amount_min = 0.6
	wake.scale_amount_max = 1.2
	wake.color = Color(0.85, 0.95, 1.0, 0.55)
	var wake_mesh := SphereMesh.new()
	wake_mesh.radius = 0.06
	wake_mesh.height = 0.12
	wake_mesh.radial_segments = 6
	wake_mesh.rings = 4
	wake_mesh.material = MeshBuilder.mat(Color(0.85, 0.95, 1.0, 0.5))
	wake.mesh = wake_mesh
	wake.position = Vector3(0, 0.7, 0.9)
	wake.emitting = false
	add_child(wake)
	_wake = wake


func _limb(parent: Node, side: float, mat: Material) -> Array:
	# Пивот плеча -> верхняя часть руки -> пивот локтя -> предплечье и кисть.
	var shoulder := Node3D.new()
	shoulder.position = Vector3(0.5 * side, 0.05, -0.38)
	parent.add_child(shoulder)
	MeshBuilder.sphere(shoulder, Vector3.ZERO, 0.19, mat)
	MeshBuilder.capsule(shoulder, Vector3(0.1 * side, -0.16, 0.06), 0.14, 0.55, mat, Vector3(18, 0, 18.0 * side))
	var elbow := Node3D.new()
	elbow.position = Vector3(0.2 * side, -0.34, 0.14)
	shoulder.add_child(elbow)
	MeshBuilder.sphere(elbow, Vector3.ZERO, 0.17, MeshBuilder.mat(Color(0.16, 0.18, 0.22)))
	MeshBuilder.capsule(elbow, Vector3(0.06 * side, -0.12, 0.18), 0.12, 0.5, mat, Vector3(55, 0, 10.0 * side))
	MeshBuilder.box(elbow, Vector3(0.08 * side, -0.16, 0.48), Vector3(0.2, 0.12, 0.26), MeshBuilder.mat(Color(0.98, 0.78, 0.58)))
	return [shoulder, elbow]


func _leg(parent: Node, side: float, mat: Material, dark: Material) -> Array:
	# Пивот бедра -> бедро -> пивот колена -> голень и ласта.
	var hip := Node3D.new()
	hip.position = Vector3(0.19 * side, -0.05, 0.62)
	parent.add_child(hip)
	MeshBuilder.capsule(hip, Vector3(0, -0.02, 0.3), 0.17, 0.75, mat, Vector3(90, 0, 0))
	var knee := Node3D.new()
	knee.position = Vector3(0, -0.04, 0.62)
	hip.add_child(knee)
	MeshBuilder.sphere(knee, Vector3(0, 0.08, 0), 0.19, MeshBuilder.mat(Color(0.16, 0.18, 0.22)))
	MeshBuilder.capsule(knee, Vector3(0, 0, 0.26), 0.14, 0.6, dark, Vector3(90, 0, 0))
	# Ласта: основная пластина + загнутый носок.
	MeshBuilder.box(knee, Vector3(0, 0.03, 0.72), Vector3(0.26, 0.06, 0.55), _fin_mat)
	MeshBuilder.box(knee, Vector3(0, 0.09, 1.02), Vector3(0.24, 0.06, 0.18), _fin_mat, Vector3(-24, 0, 0))
	return [hip, knee]


func _build_diver() -> void:
	var teal := MeshBuilder.mat(Color(0.08, 0.56, 0.64))
	var teal_dark := MeshBuilder.mat(Color(0.06, 0.42, 0.5))
	var teal_darker := MeshBuilder.mat(Color(0.05, 0.36, 0.43))
	_fin_mat = MeshBuilder.mat(Color(1.0, 0.5, 0.15), 0.35)
	var skin := MeshBuilder.mat(Color(0.98, 0.78, 0.58))
	var orange := MeshBuilder.mat(Color(1.0, 0.5, 0.15))
	var silver := MeshBuilder.mat(Color(0.8, 0.84, 0.88))
	var dark := MeshBuilder.mat(Color(0.16, 0.18, 0.22))
	var yellow := MeshBuilder.mat(Color(1.0, 0.78, 0.2))

	# Тело горизонтально лицом к -Z.
	MeshBuilder.capsule(_visual, Vector3(0, 0, 0.18), 0.43, 1.55, teal, Vector3(90, 0, 0))
	MeshBuilder.sphere(_visual, Vector3(0, 0, 0.66), 0.41, teal_dark, Vector3(1.0, 0.95, 1.0))
	MeshBuilder.cyl(_visual, Vector3(0, 0, 0.5), 0.45, 0.45, 0.2, MeshBuilder.mat(Color(0.16, 0.2, 0.24)), Vector3(90, 0, 0))
	MeshBuilder.box(_visual, Vector3(0, 0.42, 0.5), Vector3(0.22, 0.1, 0.22), MeshBuilder.mat(Color(1.0, 0.8, 0.3), 0.6))
	# Светоотражающие полоски на рукавах позже — грудной фонарь и лампочка.
	MeshBuilder.sphere(_visual, Vector3(0, -0.32, -0.42), 0.1, MeshBuilder.mat(Color(1.0, 0.95, 0.7), 1.6))
	# Жилет (BCD), ремни и пряжка пояса.
	MeshBuilder.box(_visual, Vector3(0.42, 0.08, -0.18), Vector3(0.2, 0.6, 0.75), teal_dark, Vector3(0, 0, 8))
	MeshBuilder.box(_visual, Vector3(-0.42, 0.08, -0.18), Vector3(0.2, 0.6, 0.75), teal_dark, Vector3(0, 0, -8))
	for sx2: float in [-0.26, 0.26]:
		MeshBuilder.box(_visual, Vector3(sx2, 0.38, -0.05), Vector3(0.17, 0.09, 0.85), MeshBuilder.mat(Color(0.16, 0.18, 0.22)), Vector3(24, 0, 0))
	MeshBuilder.box(_visual, Vector3(0, -0.44, 0.42), Vector3(0.24, 0.14, 0.1), MeshBuilder.mat(Color(1.0, 0.8, 0.3), 0.7))
	# Подводный фонарь на груди: ярче, когда инструмент зажат.
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0, -0.32, -0.52)
	_spot.rotation_degrees = Vector3(-6, 0, 0)
	_spot.light_color = Color(1.0, 0.95, 0.8)
	_spot.light_energy = 0.7
	_spot.spot_range = 20.0
	_spot.spot_angle = 34.0
	_visual.add_child(_spot)

	# Руки и ноги на пивотах.
	var arm_l_parts: Array = _limb(_visual, -1.0, teal)
	var arm_r_parts: Array = _limb(_visual, 1.0, teal)
	_arm_l = arm_l_parts[0]
	_forearm_l = arm_l_parts[1]
	_arm_r = arm_r_parts[0]
	_forearm_r = arm_r_parts[1]
	var legs_l: Array = _leg(_visual, -1.0, teal_dark, teal_darker)
	var legs_r: Array = _leg(_visual, 1.0, teal_dark, teal_darker)
	_leg_l = legs_l[0]
	_shin_l = legs_l[1]
	_leg_r = legs_r[0]
	_shin_r = legs_r[1]

	# Инструмент в правой руке (меняется с тиром) и цвета экипировки.
	_tool_root = Node3D.new()
	_tool_root.position = Vector3(0.08, -0.16, 0.48)
	_tool_root.rotation_degrees = Vector3(-78, 0, -8)
	_forearm_r.add_child(_tool_root)
	_build_tool(GameState.tool_tier)
	_apply_tank_tier(GameState.backpack_tier)
	_apply_fin_tier(GameState.fin_tier)

	# Баллон: тело, два ремня, вентиль и шланг к регулятору.
	_tank_mi = MeshBuilder.capsule(_visual, Vector3(0, 0.46, 0.2), 0.25, 1.1, silver, Vector3(90, 0, 0))
	for zz: float in [-0.08, 0.45]:
		MeshBuilder.cyl(_visual, Vector3(0, 0.46, zz), 0.27, 0.27, 0.13, dark, Vector3(90, 0, 0))
	MeshBuilder.sphere(_visual, Vector3(0, 0.54, -0.38), 0.1, orange)
	MeshBuilder.cyl(_visual, Vector3(0.3, 0.34, -0.5), 0.045, 0.045, 0.55, dark, Vector3(38, 0, -18))
	MeshBuilder.cyl(_visual, Vector3(0.22, 0.05, -0.78), 0.045, 0.045, 0.5, dark, Vector3(72, 0, -8))

	# Голова: капюшон сзади-сверху, лицо, глаза, маска со стеклом, регулятор.
	MeshBuilder.sphere(_visual, Vector3(0, 0.2, -0.8), 0.39, teal_dark, Vector3(1.0, 0.95, 1.0))
	MeshBuilder.sphere(_visual, Vector3(0, 0.0, -0.94), 0.33, skin)
	var eye_mat := MeshBuilder.mat(Color(0.08, 0.08, 0.12))
	for side: float in [-1.0, 1.0]:
		MeshBuilder.sphere(_visual, Vector3(0.13 * side, 0.06, -1.2), 0.055, eye_mat)
		MeshBuilder.sphere(_visual, Vector3(0.13 * side - 0.02, 0.1, -1.24), 0.02, MeshBuilder.mat(Color.WHITE, 0.8))
	MeshBuilder.box(_visual, Vector3(0, -0.13, -1.18), Vector3(0.16, 0.035, 0.03), MeshBuilder.mat(Color(0.45, 0.25, 0.18)), Vector3(0, 0, 6))
	# Маска: рама и прозрачное стекло спереди.
	MeshBuilder.box(_visual, Vector3(0, 0.13, -1.16), Vector3(0.62, 0.27, 0.14), MeshBuilder.mat(Color(0.1, 0.34, 0.7)))
	MeshBuilder.box(_visual, Vector3(0, 0.13, -1.25), Vector3(0.52, 0.19, 0.05), MeshBuilder.mat(Color(0.6, 0.92, 1.0, 0.35), 0.5))
	MeshBuilder.box(_visual, Vector3(0, 0.2, -1.28), Vector3(0.52, 0.05, 0.02), MeshBuilder.mat(Color(1, 1, 1, 0.7)))
	# Дыхательная трубка и регулятор во рту.
	MeshBuilder.cyl(_visual, Vector3(0.34, 0.36, -0.9), 0.05, 0.05, 0.55, yellow, Vector3(0, 0, -10))
	MeshBuilder.cyl(_visual, Vector3(0.36, 0.62, -0.9), 0.06, 0.06, 0.16, yellow, Vector3(0, 0, 70))
	MeshBuilder.cyl(_visual, Vector3(0, -0.12, -1.08), 0.09, 0.1, 0.2, dark, Vector3(90, 0, 0))
	MeshBuilder.sphere(_visual, Vector3(0, -0.12, -1.2), 0.07, MeshBuilder.mat(Color(0.5, 0.55, 0.6)))


func _apply_tank_tier(tier: int) -> void:
	_shown_bp_tier = tier
	if _tank_mi != null and tier >= 0 and tier < TANK_COLORS.size():
		_tank_mi.material_override = MeshBuilder.mat(TANK_COLORS[tier], 0.25 + 0.12 * float(tier))
		_tank_mi.scale = Vector3.ONE * (1.0 + 0.03 * float(tier))


func _apply_fin_tier(tier: int) -> void:
	_shown_fin_tier = tier
	if _fin_mat != null and tier >= 0 and tier < FIN_COLORS.size():
		_fin_mat.albedo_color = FIN_COLORS[tier]
		_fin_mat.emission = FIN_COLORS[tier]
		_fin_mat.emission_energy_multiplier = 0.25 + 0.12 * float(tier)


func _build_tool(tier: int) -> void:
	_shown_tool_tier = tier
	if _tool_root == null:
		return
	for c: Node in _tool_root.get_children():
		_tool_root.remove_child(c)
		c.free()
	var brown := MeshBuilder.mat(Color(0.48, 0.32, 0.18))
	if tier <= 1:
		var handle_col: Material = brown if tier == 0 else MeshBuilder.mat(Color(0.16, 0.45, 0.55))
		MeshBuilder.cyl(_tool_root, Vector3(0, 0.3, 0), 0.045, 0.05, 0.6, handle_col)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.2
		ring.outer_radius = 0.3
		ring.rings = 20
		ring.ring_segments = 8
		MeshBuilder.add_mesh(_tool_root, ring, Vector3(0, 0.74, 0), MeshBuilder.mat(Color(0.75, 0.8, 0.85) if tier == 0 else Color(0.35, 0.85, 0.95), 0.5), Vector3(90, 0, 0))
		MeshBuilder.cone(_tool_root, Vector3(0, 0.52, 0), 0.22, 0.42, MeshBuilder.mat(Color(0.9, 0.97, 1.0, 0.45)), Vector3(180, 0, 0))
	elif tier == 5:
		MeshBuilder.cyl(_tool_root, Vector3(0, 0.45, 0), 0.05, 0.055, 0.9, MeshBuilder.mat(Color(0.35, 0.45, 0.6)))
		MeshBuilder.cone(_tool_root, Vector3(0, 1.08, 0), 0.13, 0.5, MeshBuilder.mat(Color(0.4, 0.9, 1.0), 1.5))
		MeshBuilder.sphere(_tool_root, Vector3(0, 0.8, 0), 0.09, MeshBuilder.mat(Color(1.0, 0.45, 0.7), 1.2))
	elif tier == 7:
		MeshBuilder.cyl(_tool_root, Vector3(0, 0.5, 0), 0.05, 0.055, 1.0, MeshBuilder.mat(Color(0.72, 0.5, 0.2), 0.5))
		var ring2 := TorusMesh.new()
		ring2.inner_radius = 0.16
		ring2.outer_radius = 0.24
		ring2.rings = 20
		ring2.ring_segments = 8
		MeshBuilder.add_mesh(_tool_root, ring2, Vector3(0, 1.08, 0), MeshBuilder.mat(Color(1.0, 0.8, 0.25), 0.9), Vector3(90, 0, 0))
		MeshBuilder.sphere(_tool_root, Vector3(0, 1.08, 0), 0.13, MeshBuilder.mat(Color(0.45, 0.9, 1.0), 1.6))
		MeshBuilder.cone(_tool_root, Vector3(0, 0.9, 0), 0.09, 0.28, MeshBuilder.mat(Color(1.0, 0.8, 0.25), 0.9), Vector3(180, 0, 0))
	else:
		var cols: Array[Color] = [Color(1.0, 0.5, 0.68), Color(1.0, 0.45, 0.3), Color(0.85, 0.25, 0.2), Color(1.0, 0.78, 0.25)]
		var fcol: Color = cols[clampi(tier - 2, 0, 3)]
		var fmat := MeshBuilder.mat(fcol, 0.55)
		MeshBuilder.cyl(_tool_root, Vector3(0, 0.28, 0), 0.05, 0.055, 0.56, brown)
		MeshBuilder.sphere(_tool_root, Vector3(0, 0.58, 0), 0.1, fmat)
		for dx: float in [-0.15, 0.0, 0.15]:
			MeshBuilder.cone(_tool_root, Vector3(dx, 0.84, 0), 0.055, 0.44, fmat, Vector3(0, 0, rad_to_deg(dx * 1.4)))
		if tier == 6:
			MeshBuilder.sphere(_tool_root, Vector3(0, 0.62, 0), 0.07, MeshBuilder.mat(Color(1.0, 0.45, 0.7), 1.3))


func apply_slow(duration: float) -> void:
	slow_timer = maxf(slow_timer, duration)


func apply_speed_boost(duration: float) -> void:
	_boost_timer = maxf(_boost_timer, duration)


func collect_point() -> Vector3:
	return global_position + Vector3(0, 1.3, 0)


func _physics_process(delta: float) -> void:
	if slow_timer > 0.0:
		slow_timer -= delta
	if _boost_timer > 0.0:
		_boost_timer -= delta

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
	if _boost_timer > 0.0:
		speed *= 1.3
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
	position.y = TerrainHeight.height(position.x, position.z)

	var moving: bool = move.length() > 0.05
	_moving_factor = lerpf(_moving_factor, 1.0 if moving else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if moving:
		var target_yaw: float = atan2(-move.x, -move.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))


func _process(delta: float) -> void:
	_anim += delta
	_kick_phase += delta * (2.5 + 9.0 * _moving_factor)
	if GameState.tool_tier != _shown_tool_tier:
		_build_tool(GameState.tool_tier)
	if GameState.backpack_tier != _shown_bp_tier:
		_apply_tank_tier(GameState.backpack_tier)
	if GameState.fin_tier != _shown_fin_tier:
		_apply_fin_tier(GameState.fin_tier)
	if _tool_root != null:
		var swing: float = sin(_anim * 9.0) * 0.4 if GameState.tool_active else 0.0
		_tool_root.rotation.x = deg_to_rad(-78.0) + swing
	if _spot != null:
		var target_energy: float = 2.4 if GameState.tool_active else 0.7
		_spot.light_energy = lerpf(_spot.light_energy, target_energy, clampf(delta * 6.0, 0.0, 1.0))
	if _wake != null:
		_wake.emitting = _moving_factor > 0.25
	var kick: float = sin(_kick_phase)
	var mf: float = _moving_factor
	if _leg_l != null:
		_leg_l.rotation.x = kick * 0.32 * mf
		_leg_r.rotation.x = -kick * 0.32 * mf
		_shin_l.rotation.x = sin(_kick_phase - 1.1) * 0.42 * mf
		_shin_r.rotation.x = sin(_kick_phase - 1.1 + PI) * 0.42 * mf
	if _arm_l != null:
		if GameState.tool_active:
			_arm_l.rotation.x = -1.1 + sin(_anim * 9.0) * 0.3
			_arm_r.rotation.x = -1.1 + sin(_anim * 9.0 + PI) * 0.3
		else:
			_arm_l.rotation.x = -kick * 0.4 * mf
			_arm_r.rotation.x = kick * 0.4 * mf
	if _forearm_l != null and _forearm_l != _arm_l:
		_forearm_l.rotation.x = -0.35 - kick * 0.3 * mf
	if _forearm_r != null and _forearm_r != _arm_r:
		_forearm_r.rotation.x = -0.35 + kick * 0.3 * mf
	_visual.position.y = 1.15 + sin(_anim * 2.2) * 0.07
	_visual.rotation.x = sin(_kick_phase * 0.5) * 0.05 * mf
	if _slow_ring != null:
		_slow_ring.visible = slow_timer > 0.0
		if _slow_ring.visible:
			_slow_ring.rotation.y += delta * 2.5
