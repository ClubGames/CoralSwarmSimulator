extends Node2D

## Стрелка-указатель: ведёт к конвертеру, когда баллон полон,
## и к квестодателю, когда квест можно сдать.

var follow_node: Node2D = null
var target_pos: Vector2 = Vector2.ZERO
var is_active: bool = false

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if follow_node == null or not is_instance_valid(follow_node):
		return
	visible = is_active
	if not is_active:
		return
	var to: Vector2 = target_pos - follow_node.global_position
	if to.length() < 120.0:
		visible = false
		return
	global_position = follow_node.global_position + to.normalized() * 96.0
	rotation = to.angle()
	queue_redraw()


func _draw() -> void:
	var bounce: float = sin(_time * 6.0) * 5.0
	var pts := PackedVector2Array([
		Vector2(26 + bounce, 0), Vector2(-14 + bounce, -15), Vector2(-6 + bounce, 0), Vector2(-14 + bounce, 15),
	])
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.25, 0.95))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.12))
