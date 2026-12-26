extends Node3D

## Ворота между зонами в 3D: стена из пузырьковых колонн на всю глубину
## зоны, коралловые столбы и табличка с нужным уровнем. С уровнем ворота
## растворяются (колонны скрываются, коллизия отключается).

var req_level: int = 1
var zone_from: int = 0
var zone_name: String = ""

var _body: StaticBody3D
var _open: bool = false
var _time: float = 0.0
var _columns: Array[Node3D] = []
var _sign: Label3D


func setup(p_x: float, p_zone_from: int) -> void:
	global_position = Vector3(p_x, TerrainHeight.height(p_x, 0.0) - 2.5, 0)
	zone_from = p_zone_from
	var next_zone: Dictionary = GameData.ZONES[p_zone_from + 1]
	req_level = int(next_zone["req_level"])
	zone_name = String(next_zone["name"])

	var bubble_mat := MeshBuilder.mat(Color(0.55, 0.85, 1.0, 0.32), 0.35)
	var col_i: int = 0
	var z: float = -90.0
	while z <= 90.0:
		var col_node := Node3D.new()
		col_node.position = Vector3(0, 0, z)
		add_child(col_node)
		MeshBuilder.cyl(col_node, Vector3(0, 2.9, 0), 0.45, 0.55, 9.8, bubble_mat)
		MeshBuilder.sphere(col_node, Vector3(0, 8.3, 0), 0.5, bubble_mat)
		for b: int in range(3):
			MeshBuilder.sphere(col_node, Vector3(randf_range(-0.3, 0.3), 1.2 + float(b) * 1.9, randf_range(-0.3, 0.3)),
				0.16 + float(b) * 0.05, MeshBuilder.mat(Color(0.85, 0.95, 1.0, 0.45), 0.4))
		_columns.append(col_node)
		z += 6.0
		col_i += 1

	# Столбы из камней и кораллов по краям.
	for side_z: float in [-93.0, 93.0]:
		MeshBuilder.sphere(self, Vector3(0, 1.0, side_z), 1.6, MeshBuilder.mat(Color(0.45, 0.5, 0.55)), Vector3(1.0, 1.3, 1.0))
		MeshBuilder.cone(self, Vector3(0, 3.1, side_z), 0.7, 2.0, MeshBuilder.mat(Color(1.0, 0.55, 0.6)))

	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 14.0, 196.0)
	shape.shape = box
	shape.position = Vector3(0, 5.0, 0)
	_body.add_child(shape)
	add_child(_body)

	_sign = MeshBuilder.label3d(self, "Уровень %d\n%s" % [req_level, zone_name], Vector3(0, 5.4, 0), 72, Color(1, 1, 1))
	_sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sign.rotation_degrees = Vector3(0, -90, 0)
	_sign.pixel_size = 0.012

	_refresh()
	GameState.level_up.connect(_on_level_up)


func _on_level_up(_new_level: int) -> void:
	_refresh()


func _refresh() -> void:
	_open = GameState.level >= req_level
	if _body != null:
		_body.collision_layer = 0 if _open else 1
	if _sign != null:
		_sign.visible = not _open
	for c: Node3D in _columns:
		c.visible = not _open


func is_open() -> bool:
	return _open


func refresh() -> void:
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	if _open:
		return
	for i: int in range(_columns.size()):
		_columns[i].position.x = sin(_time * 2.2 + float(i) * 1.7) * 0.18
