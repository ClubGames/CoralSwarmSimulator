extends Node3D

## Медуза-шалунья в 3D: дрейфует по кругу, при касании замедляет дайвера.

var player = null
var anchor: Vector3 = Vector3.ZERO
var drift_radius: float = 13.0

var _time: float = 0.0
var _cooldown: float = 0.0
var _seed: float = 0.0
var _dome: MeshInstance3D
var _tentacles: Array[MeshInstance3D] = []


func setup(p_player, p_anchor: Vector3, p_seed: int) -> void:
	player = p_player
	anchor = p_anchor
	_seed = float(p_seed) * 1.37
	global_position = p_anchor
	var dome_mat := MeshBuilder.mat(Color(0.72, 0.5, 1.0, 0.82), 0.35)
	_dome = MeshBuilder.sphere(self, Vector3(0, 1.7, 0), 0.95, dome_mat, Vector3(1.15, 0.8, 1.15))
	MeshBuilder.sphere(self, Vector3(-0.3, 1.95, -0.3), 0.3, MeshBuilder.mat(Color(1, 1, 1, 0.4)))
	var tent_mat := MeshBuilder.mat(Color(0.72, 0.5, 1.0, 0.55), 0.2)
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		var px: float = cos(a) * 0.55
		var pz: float = sin(a) * 0.55
		var t := MeshBuilder.cyl(self, Vector3(px, 0.75, pz), 0.045, 0.07, 1.5, tent_mat, Vector3(sin(a) * 10.0, 0, cos(a) * 10.0))
		_tentacles.append(t)
	# Глаза.
	var eye := MeshBuilder.mat(Color(0.12, 0.06, 0.25))
	MeshBuilder.sphere(self, Vector3(-0.3, 1.65, -0.85), 0.11, eye)
	MeshBuilder.sphere(self, Vector3(0.3, 1.65, -0.85), 0.11, eye)


func _process(delta: float) -> void:
	_time += delta
	_cooldown -= delta
	var target: Vector3 = anchor + Vector3(
		cos(_time * 0.23 + _seed) * drift_radius,
		0.0,
		sin(_time * 0.31 + _seed * 1.7) * drift_radius * 0.6
	)
	target.y = 0.3 + sin(_time * 1.4 + _seed) * 0.35
	global_position = global_position.lerp(target, clampf(delta * 1.6, 0.0, 1.0))
	rotation.y = _time * 0.4 + _seed
	if _dome != null:
		var pulse: float = 1.0 + sin(_time * 4.0 + _seed) * 0.09
		_dome.scale = Vector3(1.15 * pulse, 0.8 / pulse, 1.15 * pulse)
	for i: int in range(_tentacles.size()):
		_tentacles[i].rotation.z = cos(_time * 3.0 + float(i) * 1.2 + _seed) * 0.18

	if player != null and is_instance_valid(player) and _cooldown <= 0.0:
		if global_position.distance_to(player.global_position + Vector3(0, 1.2, 0)) < 2.3:
			_cooldown = 3.0
			if player.has_method("apply_slow"):
				player.call("apply_slow", 2.0)
			Sound.play_splash()
