extends Node2D

## Медуза-шалунья: дрейфует по зоне и, если дайвер её коснулся,
## слегка замедляет его (без урона). Дёргается и убегает после касания.

var player = null
var anchor: Vector2 = Vector2.ZERO
var drift_radius: float = 260.0

var _time: float = 0.0
var _cooldown: float = 0.0
var _seed: int = 0


func setup(p_player, p_anchor: Vector2, p_seed: int) -> void:
	player = p_player
	anchor = p_anchor
	_seed = p_seed
	global_position = p_anchor


func _process(delta: float) -> void:
	_time += delta
	_cooldown -= delta
	var target: Vector2 = anchor + Vector2(
		cos(_time * 0.23 + float(_seed)) * drift_radius,
		sin(_time * 0.31 + float(_seed) * 1.7) * drift_radius * 0.55
	)
	global_position = global_position.lerp(target, clampf(delta * 1.6, 0.0, 1.0))

	if player != null and is_instance_valid(player) and _cooldown <= 0.0:
		if global_position.distance_to(player.global_position) < 74.0:
			_cooldown = 3.0
			if player.has_method("apply_slow"):
				player.call("apply_slow", 2.0)
			Sound.play_splash()

	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(_time * 4.0 + float(_seed)) * 0.12
	var col := Color(0.72, 0.5, 1.0, 0.85)
	# Щупальца.
	for i: int in range(6):
		var bx: float = -25.0 + float(i) * 10.0
		var sway: float = sin(_time * 3.0 + float(i) * 1.2 + float(_seed)) * 8.0
		var prev := Vector2(bx, 8)
		for s: int in range(1, 4):
			var f: float = float(s) / 3.0
			var pt := Vector2(bx + sway * f, 8.0 + 34.0 * f)
			draw_line(prev, pt, Color(col.r, col.g, col.b, 0.6), 4.0, true)
			prev = pt
	# Купол.
	var pts := PackedVector2Array()
	for i: int in range(15):
		var a: float = PI * float(i) / 14.0
		pts.append(Vector2(cos(a) * 34.0 * pulse, -sin(a) * 30.0 * pulse + 10.0))
	draw_colored_polygon(pts, col)
	draw_circle(Vector2(-8, -12), 7.0, Color(1, 1, 1, 0.35))
	draw_circle(Vector2(9, -9), 4.5, Color(1, 1, 1, 0.3))
	# Глаза.
	draw_circle(Vector2(-8, -4), 3.0, Color(0.12, 0.06, 0.25))
	draw_circle(Vector2(8, -4), 3.0, Color(0.12, 0.06, 0.25))
