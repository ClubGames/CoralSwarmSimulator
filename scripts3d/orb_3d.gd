extends Node3D

## Пылинка планктона в 3D: взлетает из цветка и летит к дайверу;
## если баллон полон — кружит рядом и ждёт.

signal arrived(ptype: String, at_pos: Vector3)

var ptype: String = "sunny"
var target = null

var _vel: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _wait_angle: float = 0.0
var _root: Node3D


func setup(p_pos: Vector3, p_type: String, p_target) -> void:
	global_position = p_pos
	ptype = p_type
	target = p_target
	_vel = Vector3(randf_range(-3.0, 3.0), randf_range(2.0, 5.0), randf_range(-3.0, 3.0))
	_wait_angle = randf_range(0.0, TAU)
	_root = Node3D.new()
	add_child(_root)
	var idx: int = GameData.plankton_index(ptype)
	var col: Color = Color(1.0, 0.84, 0.3) if ptype == "bonus" else (GameData.PLANKTON_COLORS[idx] if idx >= 0 else Color.WHITE)
	var orb_r: float = 0.26 if ptype == "bonus" else 0.17
	MeshBuilder.sphere(_root, Vector3.ZERO, orb_r, MeshBuilder.mat(Color(col.r, col.g, col.b, 0.9), 1.5))
	MeshBuilder.sphere(_root, Vector3.ZERO, orb_r * 0.5, MeshBuilder.mat(Color.WHITE, 1.8))
	if ptype == "bonus":
		MeshBuilder.cone(_root, Vector3(0, orb_r + 0.12, 0), 0.1, 0.26, MeshBuilder.mat(Color(1.0, 0.84, 0.3), 1.4))


func _dest() -> Vector3:
	if target != null and is_instance_valid(target) and target.has_method("collect_point"):
		return target.call("collect_point")
	if target != null and is_instance_valid(target):
		return target.global_position + Vector3(0, 1.3, 0)
	return global_position


func _process(delta: float) -> void:
	_time += delta
	if _root != null:
		var pulse: float = 1.0 + sin(_time * 9.0) * 0.16
		_root.scale = Vector3.ONE * pulse
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	var dest: Vector3 = _dest()
	var dist: float = global_position.distance_to(dest)
	if GameState.backpack_full() and dist > 3.4:
		_wait_angle += delta * 2.2
		var stand: Vector3 = dest + Vector3(cos(_wait_angle) * 2.0, sin(_time * 3.0) * 0.3, sin(_wait_angle) * 2.0)
		_vel = _vel.lerp((stand - global_position) * 3.5, clampf(delta * 4.0, 0.0, 1.0))
		global_position += _vel * delta
	else:
		var desired: Vector3 = (dest - global_position).normalized() * clampf(dist * 7.0, 10.0, 34.0)
		_vel = _vel.lerp(desired, clampf(delta * 6.0, 0.0, 1.0))
		global_position += _vel * delta
		if dist < 0.9:
			arrived.emit(ptype, global_position)
			queue_free()
