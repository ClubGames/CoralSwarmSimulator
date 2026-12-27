class_name MeshBuilder
extends RefCounted

## Статические помощники для сборки low-poly мира из примитивов
## в стиле Bee Swarm Simulator: материалы с кэшем, меши, таблички.

const TEX_SAND: Texture2D = preload("res://textures/sand.png")
const TEX_ROCK: Texture2D = preload("res://textures/rock.png")
const TEX_WOOD: Texture2D = preload("res://textures/wood.png")
const TEX_STONE: Texture2D = preload("res://textures/stone.png")
const TEX_SURFACE: Texture2D = preload("res://textures/surface.png")

static var _mat_cache: Dictionary = {}


static func mat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s|%f" % [c.to_html(), emission]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.metallic = 0.0
	if c.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = emission
	_mat_cache[key] = m
	return m


static func tex_mat(c: Color, tex: Texture2D, emission: float = 0.0) -> StandardMaterial3D:
	var m := mat(c, emission).duplicate() as StandardMaterial3D
	if tex != null:
		m.albedo_texture = tex
	return m


static func ray_mat() -> StandardMaterial3D:
	var key: String = "ray"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.65, 0.9, 1.0, 0.05)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m


static func add_mesh(parent: Node, mesh: Mesh, pos: Vector3, material: Material,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if material != null:
		mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	# Тени включаем всем непрозрачным мешам; прозрачные не отбрасывают.
	var transparent: bool = material is StandardMaterial3D and (material as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if transparent else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func box(parent: Node, pos: Vector3, size: Vector3, material: Material,
		rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add_mesh(parent, m, pos, material, rot_deg)


static func sphere(parent: Node, pos: Vector3, radius: float, material: Material,
		scl: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 9
	return add_mesh(parent, m, pos, material, rot_deg, scl)


static func cyl(parent: Node, pos: Vector3, r_top: float, r_bottom: float, height: float,
		material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = 12
	return add_mesh(parent, m, pos, material, rot_deg)


static func cone(parent: Node, pos: Vector3, radius: float, height: float,
		material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return cyl(parent, pos, 0.0, radius, height, material, rot_deg)


static func capsule(parent: Node, pos: Vector3, radius: float, height: float,
		material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 6
	return add_mesh(parent, m, pos, material, rot_deg)


static func ground_plane(parent: Node, pos: Vector3, size: Vector2, material: Material) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = size
	return add_mesh(parent, m, pos, material)


static func label3d(parent: Node, text: String, pos: Vector3, font_size: int,
		color: Color = Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = maxi(font_size / 8, 8)
	l.outline_modulate = Color(0.0, 0.08, 0.16, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	parent.add_child(l)
	return l
