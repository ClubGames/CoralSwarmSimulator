extends Node3D

## Прилавок магазина в 3D — гигантская ракушка с жемчужиной.
## Верхняя створка медленно открывается и закрывается.

var _time: float = 0.0
var _top_pivot: Node3D


func _ready() -> void:
	var shell_mat := MeshBuilder.mat(Color(0.68, 0.46, 0.9))
	var shell_light := MeshBuilder.mat(Color(0.86, 0.62, 0.98))
	# Нижняя створка.
	MeshBuilder.sphere(self, Vector3(0, 0.55, 0.3), 1.3, shell_mat, Vector3(1.7, 0.65, 1.45))
	# Рёбра веером по нижней створке.
	for i: int in range(5):
		var a: float = -0.7 + float(i) * 0.35
		MeshBuilder.box(self, Vector3(sin(a) * 1.7, 1.05, 0.3 - cos(a) * 0.4), Vector3(0.14, 0.5, 1.7), shell_light, Vector3(0, rad_to_deg(-a), 0))
	# Жемчужина.
	MeshBuilder.sphere(self, Vector3(0, 1.15, 0.1), 0.62, MeshBuilder.mat(Color(0.95, 0.99, 1.0), 0.7))
	MeshBuilder.sphere(self, Vector3(-0.2, 1.45, -0.25), 0.18, MeshBuilder.mat(Color.WHITE, 1.4))
	# Верхняя створка на шарнире сзади.
	_top_pivot = Node3D.new()
	_top_pivot.position = Vector3(0, 1.0, 1.85)
	add_child(_top_pivot)
	MeshBuilder.sphere(_top_pivot, Vector3(0, 0.25, -1.7), 1.3, shell_light, Vector3(1.7, 0.6, 1.45))
	for i: int in range(5):
		var a2: float = -0.7 + float(i) * 0.35
		MeshBuilder.box(_top_pivot, Vector3(sin(a2) * 1.7, 0.55, -1.7 - cos(a2) * 0.3), Vector3(0.14, 0.45, 1.6), shell_mat, Vector3(0, rad_to_deg(-a2), 0))

	MeshBuilder.label3d(self, "МАГАЗИН", Vector3(0, 4.1, 0), 84, Color(1.0, 0.85, 0.4))


func _process(delta: float) -> void:
	_time += delta
	if _top_pivot != null:
		_top_pivot.rotation.x = -0.42 + sin(_time * 1.7) * 0.1
