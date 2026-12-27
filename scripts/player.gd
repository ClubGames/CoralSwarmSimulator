extends CharacterBody2D

## Игрок-дайвер: WASD/стрелки + виртуальный джойстик, спринт на Shift,
## процедурная отрисовка аквалангиста сверху с взмахами ласт.

signal moved

var touch_vector: Vector2 = Vector2.ZERO
var slow_timer: float = 0.0
var facing_angle: float = -PI * 0.5
var _anim_time: float = 0.0
var _moving: bool = false
var _bubble_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	# Пузырьки из-под маски.
	var particles := CPUParticles2D.new()
	particles.amount = 10
	particles.lifetime = 1.4
	particles.direction = Vector2(0, -1)
	particles.spread = 35.0
	particles.gravity = Vector2(0, -60)
	particles.initial_velocity_min = 18.0
	particles.initial_velocity_max = 42.0
	particles.scale_amount_min = 2.5
	particles.scale_amount_max = 5.0
	particles.color = Color(0.85, 0.95, 1.0, 0.65)
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 8.0
	particles.position = Vector2(10, -34)
	add_child(particles)


func apply_slow(duration: float) -> void:
	slow_timer = maxf(slow_timer, duration)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	if slow_timer > 0.0:
		slow_timer -= delta

	var input_vec: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if input_vec == Vector2.ZERO and touch_vector != Vector2.ZERO:
		input_vec = touch_vector
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	var sprint: bool = Input.is_physical_key_pressed(KEY_SHIFT)
	if touch_vector.length() > 0.92:
		sprint = true

	var speed: float = 330.0 * GameState.fin_mult()
	if sprint:
		speed *= 1.35
	if slow_timer > 0.0:
		speed *= 0.45

	velocity = input_vec * speed
	move_and_slide()

	# Границы мира.
	position.x = clampf(position.x, 60.0, GameData.ZONE_W * float(GameData.ZONE_COUNT) - 60.0)
	position.y = clampf(position.y, 70.0, GameData.WORLD_BOTTOM - 70.0)

	_moving = input_vec.length() > 0.05
	if _moving:
		var target: float = input_vec.angle() + PI * 0.5
		facing_angle = lerp_angle(facing_angle, target, clampf(delta * 12.0, 0.0, 1.0))
		moved.emit()
	rotation = facing_angle
	queue_redraw()

	_bubble_timer -= delta
	if _bubble_timer <= 0.0:
		_bubble_timer = 0.4


func _ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	var kick: float = sin(_anim_time * (11.0 if _moving else 4.0)) * (10.0 if _moving else 4.0)
	var bob: float = sin(_anim_time * 3.0) * 2.0

	# Тень на песке.
	draw_colored_polygon(_ellipse_points(Vector2(10, 18), 34, 42), Color(0, 0, 0, 0.20))

	# Ласты (взмахи ногами).
	var fin_l := PackedVector2Array([
		Vector2(-16, 34 + bob), Vector2(-30, 58 + kick), Vector2(-8, 62 + kick),
	])
	var fin_r := PackedVector2Array([
		Vector2(16, 34 + bob), Vector2(30, 58 - kick), Vector2(8, 62 - kick),
	])
	draw_colored_polygon(fin_l, Color(1.0, 0.5, 0.15))
	draw_colored_polygon(fin_r, Color(1.0, 0.5, 0.15))

	# Руки гребут в противофазе ногам.
	var arm_l: Vector2 = Vector2(-30, 18 - kick * 0.7 + bob)
	var arm_r: Vector2 = Vector2(30, 18 + kick * 0.7 + bob)
	draw_line(Vector2(-16, -8 + bob), arm_l, Color(0.1, 0.55, 0.62), 13.0, true)
	draw_line(Vector2(16, -8 + bob), arm_r, Color(0.1, 0.55, 0.62), 13.0, true)
	draw_circle(arm_l, 7.0, Color(0.98, 0.8, 0.62))
	draw_circle(arm_r, 7.0, Color(0.98, 0.8, 0.62))

	# Тело в гидрокостюме.
	draw_colored_polygon(_ellipse_points(Vector2(0, 10 + bob), 27, 40), Color(0.08, 0.48, 0.58))
	draw_colored_polygon(_ellipse_points(Vector2(0, 16 + bob), 27, 22), Color(0.07, 0.4, 0.5))

	# Баллон с воздухом на спине.
	var tank := Rect2(-11, -22 + bob, 22, 46)
	draw_rect(tank, Color(0.78, 0.82, 0.86))
	draw_rect(Rect2(-11, -22 + bob, 22, 10), Color(0.95, 0.45, 0.15))
	draw_circle(Vector2(0, -24 + bob), 6.0, Color(0.6, 0.65, 0.7))

	# Голова с маской и трубкой.
	draw_circle(Vector2(0, -38 + bob), 17.0, Color(0.98, 0.8, 0.62))
	draw_rect(Rect2(-15, -46 + bob, 30, 11), Color(0.1, 0.3, 0.65))
	draw_rect(Rect2(-15, -46 + bob, 30, 5), Color(0.45, 0.8, 1.0))
	draw_line(Vector2(14, -44 + bob), Vector2(23, -58 + bob), Color(1.0, 0.75, 0.2), 5.0, true)
	draw_line(Vector2(23, -58 + bob), Vector2(25, -50 + bob), Color(1.0, 0.75, 0.2), 5.0, true)

	# Индикатор замедления от медузы.
	if slow_timer > 0.0:
		draw_arc(Vector2.ZERO, 46.0, 0, TAU, 32, Color(0.7, 0.5, 1.0, 0.6), 3.0, true)
