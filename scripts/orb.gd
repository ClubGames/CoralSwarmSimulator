extends Node2D

## Светящаяся пылинка планктона: взлетает из цветка и сама летит к дайверу
## (если бак полон — кружит рядом и ждёт, пока игрок не освободит место).

signal arrived(ptype: String, at_pos: Vector2)

var ptype: String = "sunny"
var target: Node2D = null

var _vel: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _wait_angle: float = 0.0


func setup(p_pos: Vector2, p_type: String, p_target: Node2D) -> void:
	global_position = p_pos
	ptype = p_type
	target = p_target
	_vel = Vector2(randf_range(-60.0, 60.0), randf_range(-140.0, -60.0))
	_wait_angle = randf_range(0.0, TAU)
	z_index = 5


func _process(delta: float) -> void:
	_time += delta
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	var dest: Vector2 = target.global_position
	var dist: float = global_position.distance_to(dest)
	if GameState.backpack_full() and dist > 120.0:
		# Бак полон: пылинка ждёт рядом.
		_wait_angle += delta * 2.0
		var stand: Vector2 = dest + Vector2(cos(_wait_angle), sin(_wait_angle)) * 70.0
		_vel = _vel.lerp((stand - global_position) * 4.0, clampf(delta * 4.0, 0.0, 1.0))
		global_position += _vel * delta
	else:
		var desired: Vector2 = (dest - global_position).normalized() * clampf(dist * 7.0, 260.0, 900.0)
		_vel = _vel.lerp(desired, clampf(delta * 6.0, 0.0, 1.0))
		global_position += _vel * delta
		if dist < 34.0:
			arrived.emit(ptype, global_position)
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var idx: int = GameData.plankton_index(ptype)
	var col: Color = GameData.PLANKTON_COLORS[idx] if idx >= 0 else Color.WHITE
	var pulse: float = 1.0 + sin(_time * 9.0) * 0.18
	draw_circle(Vector2.ZERO, 11.0 * pulse, Color(col.r, col.g, col.b, 0.3))
	draw_circle(Vector2.ZERO, 5.5 * pulse, col)
	draw_circle(Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.9))
