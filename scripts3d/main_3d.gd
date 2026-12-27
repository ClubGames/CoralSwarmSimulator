extends Node3D

## Coral Swarm Simulator 3D — главный узел мира в стиле Bee Swarm:
## вид от третьего лица, орбитальная камера, low-poly океан из примитивов.
## Экономика, квесты, HUD и магазин переиспользуются из общей логики.

const Player3DScript: Script = preload("res://scripts3d/player_3d.gd")
const Helper3DScript: Script = preload("res://scripts3d/helper_3d.gd")
const Flower3DScript: Script = preload("res://scripts3d/flower_3d.gd")
const Orb3DScript: Script = preload("res://scripts3d/orb_3d.gd")
const Npc3DScript: Script = preload("res://scripts3d/npc_3d.gd")
const Gate3DScript: Script = preload("res://scripts3d/gate_3d.gd")
const Hive3DScript: Script = preload("res://scripts3d/hive_3d.gd")
const ShopStand3DScript: Script = preload("res://scripts3d/shop_stand_3d.gd")
const Jellyfish3DScript: Script = preload("res://scripts3d/jellyfish_3d.gd")
const HudScript: Script = preload("res://scripts/hud.gd")
const ShopUiScript: Script = preload("res://scripts/shop_ui.gd")

const ZONE_W3: float = 220.0
const WORLD_X3: float = 220.0 * 5.0
const PLAY_Z: float = 88.0
const SPAWN3: Vector3 = TerrainHeight.SPAWN_POS
const CONVERTER3: Vector3 = TerrainHeight.HIVE_POS
const NPC_POS3: Dictionary = {
	"turtle": Vector3(196, 0, 0),
	"octopus": Vector3(416, 0, -16),
	"crab": Vector3(636, 0, 12),
	"angler": Vector3(856, 0, -10),
	"shrimp": Vector3(1076, 0, 14),
}
const GREETINGS: Dictionary = {
	"turtle": "Здравствуй, собиратель! Я старая Тортила и видела этот риф ещё маленькой черепашкой. Помогу тебе освоиться — бери квест!",
	"octopus": "О-хо-хо! Восемь щупалец, а дел невпроворот. У меня как раз есть работёнка в Лесу келпа!",
	"crab": "Кратос, гроза коралловых садов! Клешни чешутся от нетерпения. Есть дело?",
	"angler": "Не пугайся моего фонарика. В глубине темно, зато планктон светится сам. Поможешь?",
	"shrimp": "Вулканолог Вулка на связи! Горячие гейзеры кипят, а магмовый планктон сам в руки просится!",
}
const WATER_COLORS: Array[Color] = [
	Color(0.16, 0.5, 0.72),
	Color(0.12, 0.44, 0.6),
	Color(0.14, 0.42, 0.62),
	Color(0.05, 0.2, 0.42),
	Color(0.22, 0.24, 0.34),
]
const FOG_DENS: Array[float] = [0.0075, 0.0085, 0.0085, 0.012, 0.016]
const SKY_TOPS: Array[Color] = [Color(0.5, 0.85, 1.0), Color(0.42, 0.8, 0.98), Color(0.4, 0.78, 0.98), Color(0.22, 0.55, 0.88), Color(0.3, 0.55, 0.82)]
const SKY_HORIZONS: Array[Color] = [Color(0.3, 0.68, 0.9), Color(0.26, 0.64, 0.88), Color(0.28, 0.66, 0.9), Color(0.13, 0.44, 0.76), Color(0.19, 0.44, 0.7)]
const SKY_GROUNDS: Array[Color] = [Color(0.09, 0.36, 0.52), Color(0.08, 0.33, 0.5), Color(0.09, 0.34, 0.52), Color(0.04, 0.2, 0.42), Color(0.07, 0.22, 0.38)]

var player
var hud
var shop_ui
var converter

var _rig: Node3D
var _pitch: Node3D
var _camera: Camera3D
var _cam_yaw: float = -PI * 0.5 + 0.35
var _cam_pitch: float = -0.58
var _cam_dist: float = 13.5
var _env: Environment

var _helpers: Array[Node3D] = []
var _npc_nodes: Dictionary = {}
var _shop_stands: Array = []
var _ambient_fish: Array[Dictionary] = []
var _nav_root: Node3D
var _snow: CPUParticles3D
var _sky_mat: ProceduralSkyMaterial
var _surface_mat: StandardMaterial3D
var _surface_mat2: StandardMaterial3D
var _sun: DirectionalLight3D
var _whale: Node3D
var _gate_crystals: Array = []
var _current_zone: int = -1
var _autosave_t: float = 0.0
var _convert_buffer_shells: int = 0
var _convert_buffer_t: float = 0.0
var _combo: int = 0
var _combo_timer: float = 0.0
var _cam_shake: float = 0.0
var _was_quest_completable: bool = false
var _dialog_npc: String = ""
var _dialog_mode: String = ""
var _is_new_game: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("world")
	var saved: Variant = GameState.load_game()
	_is_new_game = saved == null
	var start_pos: Vector3 = _convert_saved_pos(saved)
	start_pos.y = TerrainHeight.height(start_pos.x, start_pos.z)
	_setup_environment()
	_build_ground_and_decor()
	_build_landmarks()
	_build_atmosphere()
	_build_light_rays()
	_build_surface()

	# Игрок.
	player = Player3DScript.new()
	add_child(player)
	player.global_position = start_pos
	player.rotation.y = -PI * 0.5
	player.set("cam_yaw", _cam_yaw)

	# Камера: риг -> питч -> камера.
	_rig = Node3D.new()
	add_child(_rig)
	_pitch = Node3D.new()
	_rig.add_child(_pitch)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 0, _cam_dist)
	_camera.far = 380.0
	_pitch.add_child(_camera)
	_camera.current = true
	_rig.global_position = start_pos + Vector3(0, 1.6, 0)
	_rig.rotation.y = _cam_yaw
	_pitch.rotation.x = _cam_pitch

	# Ракушечный улей и магазины (стойка в каждой зоне).
	converter = Hive3DScript.new()
	add_child(converter)
	converter.global_position = _ground_pos(CONVERTER3)
	converter.set("player", player)
	converter.converted.connect(_on_converted)

	for shop_pos: Vector3 in TerrainHeight.SHOP_POSITIONS:
		var shop_stand = ShopStand3DScript.new()
		add_child(shop_stand)
		shop_stand.global_position = _ground_pos(shop_pos)
		shop_stand.set("player", player)
		_shop_stands.append(shop_stand)

	# NPC.
	for npc_id: String in NPC_POS3.keys():
		var npc = Npc3DScript.new()
		npc.set("npc_id", String(npc_id))
		add_child(npc)
		npc.set("player", player)
		npc.global_position = _ground_pos(NPC_POS3[npc_id])
		_npc_nodes[String(npc_id)] = npc

	# Ворота.
	for z: int in range(GameData.ZONE_COUNT - 1):
		var gate = Gate3DScript.new()
		add_child(gate)
		gate.setup(ZONE_W3 * float(z + 1), z)
		gate.add_to_group("gates")

	_generate_flowers()

	# Медузы со второй зоны.
	for z: int in range(1, GameData.ZONE_COUNT):
		var jelly = Jellyfish3DScript.new()
		add_child(jelly)
		var anchor := _ground_pos(Vector3(ZONE_W3 * float(z) + 110.0, 0, -40.0 + float((z * 37) % 80)))
		jelly.setup(player, anchor, z * 7 + 3)

	# Таблички зон.
	for z: int in range(GameData.ZONE_COUNT):
		var zone: Dictionary = GameData.ZONES[z]
		var txt: String = String(zone["name"])
		if int(zone["req_level"]) > 1:
			txt += "  ·  уровень %d" % int(zone["req_level"])
		var label_pos := Vector3(ZONE_W3 * float(z) + 18.0, 0, -52)
		label_pos.y = TerrainHeight.height(label_pos.x, label_pos.z) + 5.2
		MeshBuilder.label3d(self, txt, label_pos, 76, Color(1, 1, 1))

	# Стрелка-указатель (конус).
	_nav_root = Node3D.new()
	add_child(_nav_root)
	var cone_holder := Node3D.new()
	_nav_root.add_child(cone_holder)
	MeshBuilder.cyl(cone_holder, Vector3(0, 0, -0.5), 0.0, 0.42, 1.5, MeshBuilder.mat(Color(1.0, 0.82, 0.25), 1.2), Vector3(-90, 0, 0))
	_nav_root.visible = false

	# HUD и магазин.
	hud = HudScript.new()
	add_child(hud)
	shop_ui = ShopUiScript.new()
	add_child(shop_ui)
	hud.interact_requested.connect(_do_interact)
	hud.shop_requested.connect(func() -> void: shop_ui.open_shop())
	hud.save_requested.connect(_manual_save)
	hud.reset_requested.connect(_reset_game)
	hud.toggle_shadows_requested.connect(_toggle_shadows)
	hud.dialog_action.connect(_on_dialog_action)

	_sync_helpers()
	GameState.stats_changed.connect(_on_stats_changed)
	GameState.level_up.connect(_on_level_up)
	GameState.quest_completed.connect(_on_quest_completed)

	_current_zone = _zone_at(player.global_position.x)
	hud.show_zone(String(GameData.ZONES[_current_zone]["name"]))
	if _is_new_game:
		hud.show_toast("Плыви к морским цветам — рыбки соберут планктон сами!")
		await get_tree().create_timer(3.0).timeout
		hud.show_toast("Квесты даёт Черепаха Тортила — ищи знак «!» в конце рифа.")
		await get_tree().create_timer(3.0).timeout
		hud.show_toast("Магазин открывается Tab из любого места. Зажимай Space — рыбки работают быстрее!")


func _convert_saved_pos(saved: Variant) -> Vector3:
	if saved is Vector3:
		var v: Vector3 = saved
		v.y = 0.0
		v.x = clampf(v.x, 6.0, WORLD_X3 - 6.0)
		v.z = clampf(v.z, -PLAY_Z, PLAY_Z)
		return v
	if saved is Vector2:
		# Старый сейв из 2D-версии: переносим долю внутри зоны.
		var v2: Vector2 = saved
		var zone: int = clampi(int(v2.x / GameData.ZONE_W), 0, GameData.ZONE_COUNT - 1)
		var frac_x: float = clampf((v2.x - float(zone) * GameData.ZONE_W) / GameData.ZONE_W, 0.05, 0.95)
		var z3: float = clampf((v2.y - 750.0) / 750.0 * PLAY_Z, -80.0, 80.0)
		return Vector3(ZONE_W3 * float(zone) + frac_x * ZONE_W3, 0, z3)
	return SPAWN3


func _zone_at(x: float) -> int:
	return clampi(int(floor(x / ZONE_W3)), 0, GameData.ZONE_COUNT - 1)


func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = SKY_TOPS[0]
	_sky_mat.sky_horizon_color = SKY_HORIZONS[0]
	_sky_mat.ground_horizon_color = SKY_GROUNDS[0]
	_sky_mat.ground_bottom_color = SKY_GROUNDS[0].darkened(0.55)
	sky.sky_material = _sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.55, 0.82, 0.96)
	_env.ambient_light_energy = 0.9
	_env.fog_enabled = true
	_env.fog_light_color = WATER_COLORS[0].lightened(0.25)
	_env.fog_density = 0.011
	_env.glow_enabled = true
	_env.glow_intensity = 0.9
	_env.glow_strength = 1.15
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 1.03
	_env.adjustment_contrast = 1.07
	_env.adjustment_saturation = 1.22
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	var sun := _sun
	sun.rotation_degrees = Vector3(-52, -35, 12)
	sun.light_color = Color(0.92, 1.0, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 2.0
	sun.shadow_opacity = 0.55
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 140, 0)
	fill.light_color = Color(0.4, 0.7, 0.95)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)


func _ground_pos(pos: Vector3) -> Vector3:
	pos.y = TerrainHeight.height(pos.x, pos.z)
	return pos


func _build_ground_and_decor() -> void:
	_build_terrain()
	var reserved: Array[Vector3] = [CONVERTER3, SPAWN3]
	for sp: Vector3 in TerrainHeight.SHOP_POSITIONS:
		reserved.append(sp)
	for pos: Vector3 in NPC_POS3.values():
		reserved.append(pos)
	var rng := RandomNumberGenerator.new()
	for z: int in range(GameData.ZONE_COUNT):
		var zone: Dictionary = GameData.ZONES[z]
		rng.seed = 5000 + z * 131
		var decor_kind: String = String(zone["decor"])
		for i: int in range(80):
			var pos := Vector3(
				ZONE_W3 * float(z) + rng.randf_range(6.0, ZONE_W3 - 6.0), 0,
				rng.randf_range(-92.0, 92.0))
			var blocked: bool = false
			for rp: Vector3 in reserved:
				if pos.distance_to(rp) < 9.0:
					blocked = true
					break
			if blocked:
				continue
			_spawn_decor(pos, decor_kind, rng)
		_spawn_ambient_fish(z, rng)


func _build_terrain() -> void:
	# Бездна под краями мира.
	var abyss := MeshBuilder.ground_plane(self, Vector3(WORLD_X3 * 0.5, -4.5, 0), Vector2(WORLD_X3 + 600.0, 800.0), MeshBuilder.tex_mat(Color(0.1, 0.25, 0.35), MeshBuilder.TEX_SAND))
	abyss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = 2.2
	var nx: int = int(WORLD_X3 / step) + 1
	var nz: int = int(PLAY_Z * 2.0 / step) + 1
	var heights: Array = []
	for iz: int in range(nz):
		var row: Array[float] = []
		var pz: float = -PLAY_Z + float(iz) * step
		for ix: int in range(nx):
			row.append(TerrainHeight.height(float(ix) * step, pz))
		heights.append(row)
	for iz2: int in range(nz - 1):
		for ix2: int in range(nx - 1):
			var x0: float = float(ix2) * step
			var z0: float = -PLAY_Z + float(iz2) * step
			var zone_i: int = _zone_at(x0 + step * 0.5)
			var tint: Color = GameData.ZONES[zone_i]["tint"]
			var h00: float = heights[iz2][ix2]
			var h10: float = heights[iz2][ix2 + 1]
			var h01: float = heights[iz2 + 1][ix2]
			var h11: float = heights[iz2 + 1][ix2 + 1]
			var slope: float = absf(h10 - h00) + absf(h01 - h00)
			var base_col: Color = tint.darkened(0.06 + clampf(slope * 0.4, 0.0, 0.32))
			var rock_col := Color(0.42, 0.4, 0.37)
			base_col = base_col.lerp(rock_col, clampf((slope - 0.45) * 1.3, 0.0, 0.7))
			_quad(st, Vector3(x0, h00, z0), Vector3(x0 + step, h10, z0), Vector3(x0, h01, z0 + step), Vector3(x0 + step, h11, z0 + step), base_col, ix2, iz2)
	var terrain_mesh: ArrayMesh = st.commit()
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 0.95
	terrain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain_mat.albedo_texture = MeshBuilder.TEX_SAND
	var terrain_node := MeshInstance3D.new()
	terrain_node.mesh = terrain_mesh
	terrain_node.material_override = terrain_mat
	terrain_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_node)


func _terrain_jitter(ix: int, iz: int) -> float:
	var n: int = (ix * 73856093) ^ (iz * 19349663) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	return float(n & 1023) / 1023.0


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, ix: int, iz: int) -> void:
	var j: float = (_terrain_jitter(ix, iz) - 0.5) * 0.16
	var c1: Color = col.lightened(j) if j > 0.0 else col.darkened(-j)
	var nrm: Vector3 = (b - a).cross(c - a)
	if nrm.y < 0.0:
		nrm = -nrm
	nrm = nrm.normalized()
	for v: Vector3 in [a, c, b, b, c, d]:
		st.set_color(c1)
		st.set_normal(nrm)
		st.set_uv(Vector2(v.x * 0.35, v.z * 0.35))
		st.add_vertex(v)


func _spawn_decor(pos: Vector3, kind: String, rng: RandomNumberGenerator) -> void:
	pos = _ground_pos(pos)
	if rng.randf() < 0.16:
		match rng.randi_range(0, 2):
			0:
				_grass_tuft(pos, rng)
			1:
				_sponge(pos, rng)
			_:
				_pebbles(pos, rng)
		return
	var roll: int = rng.randi_range(0, 9)
	match kind:
		"kelp":
			if roll < 6:
				_seaweed(pos, rng)
			elif roll < 8:
				_rock(pos, rng)
			else:
				_shell(pos, rng)
		"coral":
			if roll < 4:
				_coral(pos, rng, Color(1.0, 0.5, 0.65))
			elif roll < 6:
				_seaweed(pos, rng)
			elif roll < 8:
				_rock(pos, rng)
			else:
				_starfish(pos, rng)
		"deep":
			if roll < 3:
				_crystal(pos, rng)
			elif roll < 5:
				_coral(pos, rng, Color(0.45, 0.62, 0.98))
			elif roll < 8:
				_rock(pos, rng)
			else:
				_shell(pos, rng)
		"vent":
			if roll < 3:
				_lava_pool(pos, rng)
			elif roll < 6:
				_rock(pos, rng, Color(0.28, 0.25, 0.24))
			elif roll < 8:
				_coral(pos, rng, Color(1.0, 0.55, 0.3))
			else:
				_seaweed(pos, rng)
		_:
			if roll < 3:
				_seaweed(pos, rng)
			elif roll < 5:
				_coral(pos, rng, Color(1.0, 0.62, 0.5))
			elif roll < 7:
				_rock(pos, rng)
			elif roll < 9:
				_shell(pos, rng)
			else:
				_starfish(pos, rng)


func _rock(pos: Vector3, rng: RandomNumberGenerator, col: Color = Color(0.5, 0.48, 0.44)) -> void:
	var s: float = rng.randf_range(0.5, 1.5)
	MeshBuilder.sphere(self, pos + Vector3(0, s * 0.32, 0), s, MeshBuilder.mat(col), Vector3(1.2, 0.7, 1.0), Vector3(0, rng.randf_range(0, 360), 0))


func _seaweed(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var green := MeshBuilder.mat(Color(0.18, 0.62, 0.32))
	var blades: int = rng.randi_range(2, 4)
	for i: int in range(blades):
		var h: float = rng.randf_range(1.6, 3.4)
		var off := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		MeshBuilder.cyl(self, pos + off + Vector3(0, h * 0.5, 0), 0.05, 0.11, h, green,
			Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9)))
		MeshBuilder.sphere(self, pos + off + Vector3(0, h, 0), 0.1, green)


func _coral(pos: Vector3, rng: RandomNumberGenerator, col: Color) -> void:
	var m := MeshBuilder.mat(col)
	var branches: int = rng.randi_range(3, 5)
	for i: int in range(branches):
		var a: float = TAU * float(i) / float(branches) + rng.randf_range(-0.3, 0.3)
		var h: float = rng.randf_range(0.8, 1.8)
		var tip := pos + Vector3(cos(a) * 0.55, h, sin(a) * 0.55)
		MeshBuilder.cyl(self, pos + (tip - pos) * 0.5 + Vector3(0, 0.1, 0), 0.09, 0.16, h, m,
			Vector3(rad_to_deg(sin(a) * 0.5), 0, rad_to_deg(-cos(a) * 0.5)))
		MeshBuilder.sphere(self, tip + Vector3(0, 0.1, 0), 0.16, MeshBuilder.mat(col.lightened(0.15)))


func _shell(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var col := Color(1.0, 0.85, 0.7) if rng.randf() > 0.5 else Color(0.92, 0.78, 0.96)
	MeshBuilder.sphere(self, pos + Vector3(0, 0.14, 0), 0.32, MeshBuilder.mat(col), Vector3(1.2, 0.45, 1.0), Vector3(0, rng.randf_range(0, 360), 0))


func _starfish(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.42
	m.bottom_radius = 0.42
	m.height = 0.12
	m.radial_segments = 5
	MeshBuilder.add_mesh(self, m, pos + Vector3(0, 0.08, 0), MeshBuilder.mat(Color(1.0, 0.55, 0.25)), Vector3(0, rng.randf_range(0, 360), 0))


func _crystal(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var m := MeshBuilder.mat(Color(0.45, 0.85, 1.0, 0.9), 0.8)
	var h: float = rng.randf_range(1.0, 2.4)
	MeshBuilder.cone(self, pos + Vector3(0, h * 0.5, 0), 0.3, h, m, Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12)))
	MeshBuilder.cone(self, pos + Vector3(0.4, h * 0.3, 0.2), 0.18, h * 0.6, m, Vector3(10, 0, -14))


func _lava_pool(pos: Vector3, rng: RandomNumberGenerator) -> void:
	MeshBuilder.cyl(self, pos + Vector3(0, 0.07, 0), rng.randf_range(0.8, 1.5), rng.randf_range(0.9, 1.6), 0.14,
		MeshBuilder.mat(Color(1.0, 0.45, 0.12), 1.3))


func _grass_tuft(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var greens: Array[Color] = [Color(0.16, 0.55, 0.28), Color(0.22, 0.65, 0.32), Color(0.12, 0.45, 0.3)]
	for i: int in range(5):
		var h: float = rng.randf_range(0.7, 1.4)
		var off := Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.45, 0.45))
		MeshBuilder.cone(self, pos + off + Vector3(0, h * 0.5, 0), 0.09, h, MeshBuilder.mat(greens[rng.randi_range(0, 2)]), Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14)))


func _sponge(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = [Color(0.95, 0.75, 0.3), Color(0.75, 0.55, 0.95), Color(1.0, 0.55, 0.35)]
	var col: Color = cols[rng.randi_range(0, 2)]
	var tubes: int = rng.randi_range(2, 3)
	for i: int in range(tubes):
		var h: float = rng.randf_range(0.7, 1.3)
		var off := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		MeshBuilder.cyl(self, pos + off + Vector3(0, h * 0.5, 0), 0.3, 0.42, h, MeshBuilder.mat(col), Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)))
		MeshBuilder.cyl(self, pos + off + Vector3(0, h + 0.02, 0), 0.2, 0.2, 0.06, MeshBuilder.mat(col.darkened(0.45)))


func _pebbles(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = [Color(0.5, 0.48, 0.45), Color(0.42, 0.42, 0.44), Color(0.58, 0.54, 0.48)]
	for i: int in range(3):
		var r: float = rng.randf_range(0.25, 0.55)
		var off := Vector3(rng.randf_range(-0.7, 0.7), r * 0.4, rng.randf_range(-0.7, 0.7))
		MeshBuilder.sphere(self, pos + off, r, MeshBuilder.mat(cols[rng.randi_range(0, 2)]), Vector3(1.2, 0.6, 1.0), Vector3(0, rng.randf_range(0, 360), 0))


func _build_surface() -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1500.0, 620.0)
	mi.mesh = plane
	_surface_mat = StandardMaterial3D.new()
	_surface_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface_mat.albedo_texture = MeshBuilder.TEX_SURFACE
	_surface_mat.albedo_color = Color(0.85, 1.05, 1.1, 0.5)
	_surface_mat.uv1_scale = Vector3(26.0, 11.0, 1.0)
	mi.material_override = _surface_mat
	mi.position = Vector3(WORLD_X3 * 0.5, 40.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mi2 := MeshInstance3D.new()
	mi2.mesh = plane
	_surface_mat2 = StandardMaterial3D.new()
	_surface_mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface_mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface_mat2.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface_mat2.albedo_texture = MeshBuilder.TEX_SURFACE
	_surface_mat2.albedo_color = Color(0.8, 1.0, 1.05, 0.3)
	_surface_mat2.uv1_scale = Vector3(17.0, 7.0, 1.0)
	mi2.material_override = _surface_mat2
	mi2.position = Vector3(WORLD_X3 * 0.5, 45.0, 0)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi2)


func _build_light_rays() -> void:
	var rays := Node3D.new()
	add_child(rays)
	var x: float = 30.0
	while x < WORLD_X3:
		MeshBuilder.box(rays, Vector3(x, 26.0, -30.0 + fmod(x * 0.7, 60.0)), Vector3(5.0, 55.0, 0.15), MeshBuilder.ray_mat(), Vector3(0, 20, 16))
		x += 85.0


func _bubble_emitter(parent: Node3D, pos: Vector3, amount: int, lifetime: float, vel: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.direction = Vector3(0, 1, 0)
	p.spread = 14.0
	p.gravity = Vector3(0, 1.4, 0)
	p.initial_velocity_min = vel * 0.7
	p.initial_velocity_max = vel * 1.15
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.color = Color(0.85, 0.95, 1.0, 0.7)
	var bm := SphereMesh.new()
	bm.radius = 0.1
	bm.height = 0.2
	bm.radial_segments = 8
	bm.rings = 6
	bm.material = MeshBuilder.mat(Color(0.85, 0.95, 1.0, 0.5))
	p.mesh = bm
	p.position = pos
	parent.add_child(p)


func _volcano(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	add_child(root)
	var rock := MeshBuilder.tex_mat(Color(0.42, 0.4, 0.38), MeshBuilder.TEX_ROCK)
	var rock2 := MeshBuilder.tex_mat(Color(0.55, 0.5, 0.46), MeshBuilder.TEX_ROCK)
	MeshBuilder.cone(root, Vector3(0, 7.0, 0), 13.0, 14.0, rock)
	MeshBuilder.cone(root, Vector3(3.5, 5.0, 2.5), 8.0, 10.0, rock2)
	MeshBuilder.cyl(root, Vector3(0, 13.6, 0), 3.4, 4.0, 1.6, rock2)
	MeshBuilder.cyl(root, Vector3(0, 14.2, 0), 2.7, 2.7, 0.5, MeshBuilder.mat(Color(1.0, 0.42, 0.08), 1.8))
	MeshBuilder.box(root, Vector3(-4.5, 6.5, 5.5), Vector3(1.1, 0.5, 9.0), MeshBuilder.mat(Color(1.0, 0.5, 0.12), 1.4), Vector3(38, 30, 0))
	for i: int in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.4
		MeshBuilder.sphere(root, Vector3(cos(a) * 12.0, 1.0, sin(a) * 12.0), randf_range(1.2, 2.2), MeshBuilder.mat(Color(0.35, 0.12, 0.08), 0.5))
	_bubble_emitter(root, Vector3(0, 14.6, 0), 26, 3.0, 2.2)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 1.6
	light.omni_range = 36.0
	light.position = Vector3(0, 13.5, 0)
	root.add_child(light)


func _shipwreck(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation.y = 0.7
	add_child(root)
	var wood := MeshBuilder.tex_mat(Color(0.95, 0.92, 0.88), MeshBuilder.TEX_WOOD)
	var wood_dark := MeshBuilder.tex_mat(Color(0.68, 0.64, 0.6), MeshBuilder.TEX_WOOD)
	MeshBuilder.box(root, Vector3(0, 1.5, 0), Vector3(9.0, 2.4, 3.4), wood, Vector3(0, 0, 7))
	MeshBuilder.box(root, Vector3(0, 2.9, 0), Vector3(8.2, 0.35, 2.9), wood_dark, Vector3(0, 0, 7))
	MeshBuilder.cone(root, Vector3(5.2, 1.8, 0), 1.7, 3.4, wood, Vector3(0, 0, -90))
	MeshBuilder.cyl(root, Vector3(0.8, 5.2, 0), 0.16, 0.22, 6.5, wood_dark, Vector3(0, 0, 14))
	MeshBuilder.cyl(root, Vector3(1.5, 6.9, 0), 0.09, 0.09, 4.6, wood_dark, Vector3(90, 0, 0))
	MeshBuilder.box(root, Vector3(1.5, 5.2, 0.35), Vector3(3.6, 3.2, 0.08), MeshBuilder.mat(Color(0.92, 0.87, 0.72)), Vector3(4, 4, 6))
	MeshBuilder.box(root, Vector3(1.2, 3.4, 0.5), Vector3(2.2, 1.6, 0.08), MeshBuilder.mat(Color(0.8, 0.74, 0.6)), Vector3(-8, -6, -14))
	for i: int in range(2):
		MeshBuilder.cyl(root, Vector3(-2.8 + float(i) * 1.1, 1.0, 2.6), 0.55, 0.62, 1.1, wood_dark)
	var anchor := Node3D.new()
	anchor.position = Vector3(3.4, 1.2, 2.2)
	anchor.rotation_degrees = Vector3(0, 30, 0)
	root.add_child(anchor)
	var iron := MeshBuilder.mat(Color(0.3, 0.32, 0.36))
	MeshBuilder.cyl(anchor, Vector3.ZERO, 0.09, 0.09, 2.2, iron)
	MeshBuilder.box(anchor, Vector3(0, 0.85, 0), Vector3(1.5, 0.16, 0.16), iron)
	MeshBuilder.box(anchor, Vector3(-0.65, -0.95, 0), Vector3(0.5, 0.5, 0.14), iron, Vector3(0, 0, 35))
	MeshBuilder.box(anchor, Vector3(0.65, -0.95, 0), Vector3(0.5, 0.5, 0.14), iron, Vector3(0, 0, -35))
	for j: int in range(4):
		MeshBuilder.box(root, Vector3(-4.0 + float(j) * 2.6, 0.4, 3.4 + float(j % 2)), Vector3(2.2, 0.18, 0.7), wood_dark, Vector3(0, float(j) * 37.0, 4))


func _castle(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation.y = -0.5
	add_child(root)
	var stone := MeshBuilder.tex_mat(Color(0.95, 0.93, 0.9), MeshBuilder.TEX_STONE)
	var stone_d := MeshBuilder.tex_mat(Color(0.72, 0.7, 0.67), MeshBuilder.TEX_STONE)
	var roof := MeshBuilder.mat(Color(0.95, 0.5, 0.62))
	MeshBuilder.cyl(root, Vector3(0, 1.2, 0), 4.2, 4.8, 2.4, stone_d)
	MeshBuilder.cyl(root, Vector3(0, 4.6, -1.2), 2.1, 2.4, 5.4, stone)
	MeshBuilder.cone(root, Vector3(0, 8.3, -1.2), 2.7, 2.4, roof)
	for sx: float in [-2.9, 2.9]:
		for sz2: float in [-2.4, 2.4]:
			MeshBuilder.cyl(root, Vector3(sx, 2.6, sz2), 1.05, 1.2, 4.4, stone)
			MeshBuilder.cone(root, Vector3(sx, 5.6, sz2), 1.55, 2.0, roof)
	MeshBuilder.box(root, Vector3(0, 1.6, 4.35), Vector3(1.8, 3.0, 0.4), MeshBuilder.mat(Color(0.16, 0.13, 0.2)))
	MeshBuilder.sphere(root, Vector3(0, 3.3, 4.4), 0.95, MeshBuilder.mat(Color(0.16, 0.13, 0.2)))
	MeshBuilder.cyl(root, Vector3(0, 10.0, -1.2), 0.06, 0.06, 1.8, stone_d)
	MeshBuilder.box(root, Vector3(0.55, 10.5, -1.2), Vector3(1.1, 0.65, 0.06), MeshBuilder.mat(Color(1.0, 0.55, 0.2), 0.6))
	for i: int in range(3):
		MeshBuilder.sphere(root, Vector3(-3.4 + float(i) * 3.4, 0.7, 4.6), 0.7, MeshBuilder.mat(Color(1.0, 0.8, 0.3), 0.5))


func _ruins(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation.y = 0.4
	add_child(root)
	var stone := MeshBuilder.tex_mat(Color(0.85, 0.86, 0.88), MeshBuilder.TEX_STONE)
	var stone_d := MeshBuilder.tex_mat(Color(0.65, 0.67, 0.7), MeshBuilder.TEX_STONE)
	var spots: Array[Vector3] = [Vector3(-3, 0, -2.5), Vector3(3, 0, -2.5), Vector3(-3, 0, 2.5), Vector3(3, 0, 2.5)]
	var heights: Array[float] = [5.2, 2.3, 5.2, 3.4]
	for i: int in range(4):
		var sp: Vector3 = spots[i]
		var hh: float = heights[i]
		MeshBuilder.cyl(root, sp + Vector3(0, hh * 0.5 + 0.3, 0), 0.55, 0.65, hh, stone)
		MeshBuilder.box(root, sp + Vector3(0, 0.2, 0), Vector3(1.5, 0.4, 1.5), stone_d)
		if hh > 5.0:
			MeshBuilder.box(root, sp + Vector3(0, hh + 0.75, 0), Vector3(1.5, 0.45, 1.5), stone_d)
	MeshBuilder.box(root, Vector3(0, 6.15, -2.5), Vector3(7.6, 0.6, 1.3), stone, Vector3(0, 0, 3))
	MeshBuilder.cyl(root, Vector3(0.5, 0.62, 1.2), 0.55, 0.55, 4.4, stone, Vector3(0, 20, 90))
	for j: int in range(4):
		MeshBuilder.sphere(root, Vector3(-4.5 + float(j) * 3.0, 0.5, 4.2 - float(j % 2)), randf_range(0.5, 0.9), stone_d)


func _giant_clam(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation.y = 0.9
	add_child(root)
	var shell := MeshBuilder.mat(Color(0.95, 0.72, 0.62))
	var shell_in := MeshBuilder.mat(Color(1.0, 0.88, 0.85), 0.4)
	MeshBuilder.sphere(root, Vector3(0, 0.7, 0), 2.3, shell, Vector3(1.15, 0.55, 1.0))
	MeshBuilder.sphere(root, Vector3(0, 1.15, 0), 2.0, shell_in, Vector3(1.05, 0.4, 0.9))
	var top := Node3D.new()
	top.position = Vector3(0, 1.5, -2.0)
	top.rotation.x = deg_to_rad(-52.0)
	root.add_child(top)
	MeshBuilder.sphere(top, Vector3(0, 0.4, 2.0), 2.3, shell, Vector3(1.15, 0.55, 1.0))
	MeshBuilder.sphere(root, Vector3(0, 1.7, 0), 0.85, MeshBuilder.mat(Color(1.0, 0.97, 0.92), 0.8))
	for i: int in range(5):
		var a: float = -0.9 + float(i) * 0.45
		MeshBuilder.cone(root, Vector3(sin(a) * 2.5, 1.1, cos(a) * 2.1), 0.22, 0.6, shell_in, Vector3(rad_to_deg(-a * 0.6), 0, rad_to_deg(a * 0.6)))


func _kelp_giant(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation_degrees = Vector3(rng.randf_range(-4, 4), rng.randf_range(0, 360), rng.randf_range(-4, 4))
	add_child(root)
	var trunk := MeshBuilder.mat(Color(0.14, 0.42, 0.22))
	var leaf := MeshBuilder.mat(Color(0.2, 0.58, 0.3))
	var h: float = rng.randf_range(11.0, 15.0)
	MeshBuilder.cyl(root, Vector3(0, h * 0.5, 0), 0.22, 0.4, h, trunk)
	for i: int in range(4):
		var a: float = TAU * float(i) / 4.0 + rng.randf_range(0, 1)
		var off := Vector3(cos(a) * rng.randf_range(1.2, 2.4), h + rng.randf_range(-0.8, 1.2), sin(a) * rng.randf_range(1.2, 2.4))
		MeshBuilder.sphere(root, off, rng.randf_range(1.6, 2.6), leaf, Vector3(1.3, 0.45, 1.3))
		MeshBuilder.cyl(root, off + Vector3(cos(a) * 0.8, -1.6, sin(a) * 0.8), 0.05, 0.12, 3.2, leaf, Vector3(rad_to_deg(sin(a) * 0.3), 0, rad_to_deg(-cos(a) * 0.3)))


func _gate_pillars(x: float) -> void:
	var rock := MeshBuilder.mat(Color(0.45, 0.47, 0.5))
	var coral := MeshBuilder.mat(Color(1.0, 0.55, 0.6))
	for sz: float in [-17.0, 17.0]:
		var base := _ground_pos(Vector3(x, 0, sz))
		MeshBuilder.sphere(self, base + Vector3(0, 1.2, 0), 1.7, rock, Vector3(1.0, 1.1, 1.0))
		MeshBuilder.sphere(self, base + Vector3(0, 3.1, 0), 1.35, rock, Vector3(1.0, 1.15, 1.0))
		MeshBuilder.sphere(self, base + Vector3(0, 4.9, 0), 1.05, rock)
		MeshBuilder.cone(self, base + Vector3(0, 6.4, 0), 0.8, 1.8, coral)
		var crys := MeshBuilder.cone(self, base + Vector3(0, 8.1, 0), 0.45, 1.6, MeshBuilder.mat(Color(0.5, 0.95, 1.0, 0.9), 1.3))
		_gate_crystals.append({"n": crys, "y": base.y + 8.1})


func _chest(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	root.rotation.y = yaw
	add_child(root)
	var wood := MeshBuilder.tex_mat(Color(1.0, 0.98, 0.95), MeshBuilder.TEX_WOOD)
	var iron := MeshBuilder.mat(Color(0.25, 0.27, 0.32))
	MeshBuilder.box(root, Vector3(0, 0.45, 0), Vector3(1.7, 0.9, 1.05), wood)
	MeshBuilder.box(root, Vector3(0, 0.98, 0.42), Vector3(1.7, 0.5, 0.12), wood, Vector3(-38, 0, 0))
	for bx: float in [-0.55, 0.55]:
		MeshBuilder.box(root, Vector3(bx, 0.48, 0), Vector3(0.16, 0.95, 1.09), iron)
	MeshBuilder.sphere(root, Vector3(0, 0.95, 0), 0.5, MeshBuilder.mat(Color(1.0, 0.8, 0.3), 0.9), Vector3(1.5, 0.45, 0.85))
	MeshBuilder.box(root, Vector3(0, 0.72, 0.56), Vector3(0.3, 0.36, 0.1), MeshBuilder.mat(Color(1.0, 0.8, 0.3), 0.9))


func _rock_arch(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = _ground_pos(pos)
	add_child(root)
	var rock := MeshBuilder.tex_mat(Color(0.55, 0.52, 0.48), MeshBuilder.TEX_ROCK)
	var torus := TorusMesh.new()
	torus.inner_radius = 3.2
	torus.outer_radius = 4.6
	torus.rings = 24
	torus.ring_segments = 10
	MeshBuilder.add_mesh(root, torus, Vector3(0, 1.2, 0), rock, Vector3(0, 90, 0))
	MeshBuilder.sphere(root, Vector3(0, 0.8, -4.4), 1.5, rock)
	MeshBuilder.sphere(root, Vector3(0, 0.8, 4.4), 1.5, rock)
	MeshBuilder.cone(root, Vector3(0, 6.4, 0), 0.7, 1.6, MeshBuilder.mat(Color(0.5, 0.95, 1.0, 0.9), 1.2))


func _build_landmarks() -> void:
	for vp: Vector3 in TerrainHeight.VOLCANOES:
		_volcano(vp)
	_shipwreck(Vector3(335, 0, -52))
	_castle(Vector3(555, 0, 48))
	_ruins(Vector3(770, 0, -45))
	_giant_clam(Vector3(120, 0, 58))
	_rock_arch(Vector3(282, 0, 0))
	_rock_arch(Vector3(698, 0, -6))
	_chest(Vector3(565, 0, -35), 0.5)
	_chest(Vector3(795, 0, 38), -0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60606
	for i: int in range(7):
		_kelp_giant(Vector3(rng.randf_range(255.0, 425.0), 0, rng.randf_range(-62.0, 62.0)), rng)
	for gx: float in TerrainHeight.GATE_XS:
		_gate_pillars(gx)


func _make_school(center: Vector3, rng: RandomNumberGenerator) -> void:
	var colors: Array[Color] = [Color(1.0, 0.65, 0.3), Color(0.5, 0.9, 1.0), Color(1.0, 0.85, 0.4), Color(0.6, 0.95, 0.75)]
	var speed: float = rng.randf_range(0.45, 0.65)
	for i: int in range(10):
		var fish := Node3D.new()
		add_child(fish)
		var col: Color = colors[rng.randi_range(0, colors.size() - 1)]
		var m := MeshBuilder.mat(col, 0.35)
		MeshBuilder.sphere(fish, Vector3.ZERO, 0.26, m, Vector3(0.8, 0.75, 1.35))
		MeshBuilder.box(fish, Vector3(0, 0, 0.38), Vector3(0.05, 0.4, 0.3), m)
		_ambient_fish.append({
			"node": fish,
			"cx": center.x,
			"cz": center.z,
			"r": rng.randf_range(7.0, 11.0),
			"speed": speed,
			"phase": TAU * float(i) / 10.0,
			"y": rng.randf_range(2.5, 5.5),
		})


func _build_atmosphere() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var caustic_mat := StandardMaterial3D.new()
	caustic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	caustic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	caustic_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	caustic_mat.albedo_color = Color(0.5, 0.95, 1.0, 0.14)
	for i: int in range(90):
		var cp := Vector3(rng.randf_range(8.0, WORLD_X3 - 8.0), 0, rng.randf_range(-82.0, 82.0))
		cp.y = TerrainHeight.height(cp.x, cp.z) + 0.07
		var patch := MeshBuilder.cyl(self, cp, rng.randf_range(2.0, 5.0), rng.randf_range(2.0, 5.0), 0.05, caustic_mat, Vector3(0, rng.randf_range(0, 360), 0))
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for vp2: Vector3 in [Vector3(150, 0, -30), Vector3(385, 0, 48), Vector3(612, 0, -52), Vector3(838, 0, 34), Vector3(1005, 0, -18)]:
		var gp := _ground_pos(vp2)
		for k: int in range(3):
			var a2: float = TAU * float(k) / 3.0
			MeshBuilder.sphere(self, gp + Vector3(cos(a2) * 1.4, 0.5, sin(a2) * 1.4), 0.7, MeshBuilder.mat(Color(0.4, 0.38, 0.36)))
		_bubble_emitter(self, gp + Vector3(0, 0.6, 0), 24, 3.6, 1.9)
	var far_mat := MeshBuilder.mat(Color(0.1, 0.22, 0.33))
	var fx: float = -10.0
	while fx < WORLD_X3 + 30.0:
		for side_sign: float in [-1.0, 1.0]:
			var fz: float = side_sign * rng.randf_range(135.0, 180.0)
			var spire := MeshBuilder.cone(self, Vector3(fx, rng.randf_range(6.0, 12.0), fz), rng.randf_range(10.0, 20.0), rng.randf_range(24.0, 44.0), far_mat)
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx += rng.randf_range(75.0, 110.0)
	_make_school(Vector3(350, 0, 18), rng)
	_make_school(Vector3(815, 0, -8), rng)
	# Кит-силуэт на горизонте.
	_whale = Node3D.new()
	var whale_mat := MeshBuilder.mat(Color(0.16, 0.3, 0.42), 0.15)
	MeshBuilder.sphere(_whale, Vector3.ZERO, 2.2, whale_mat, Vector3(1.0, 0.75, 3.2))
	MeshBuilder.sphere(_whale, Vector3(0, 0.3, -6.4), 1.5, whale_mat, Vector3(0.9, 0.7, 1.6))
	MeshBuilder.box(_whale, Vector3(0, 0.4, 7.6), Vector3(3.4, 0.25, 1.6), whale_mat, Vector3(-18, 0, 0))
	for wside: float in [-1.0, 1.0]:
		MeshBuilder.box(_whale, Vector3(2.2 * wside, -0.5, -2.5), Vector3(2.6, 0.18, 1.1), whale_mat, Vector3(0, -25.0 * wside, -12.0 * wside))
		MeshBuilder.sphere(_whale, Vector3(1.35 * wside, 0.35, -7.4), 0.22, MeshBuilder.mat(Color(0.05, 0.08, 0.12)))
	_whale.position = Vector3(-80, 15, -64)
	_whale.rotation.y = -PI * 0.5
	add_child(_whale)
	_snow = CPUParticles3D.new()
	_snow.amount = 140
	_snow.lifetime = 9.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(18, 8, 18)
	_snow.direction = Vector3(0, -1, 0)
	_snow.spread = 20.0
	_snow.gravity = Vector3(0, -0.25, 0)
	_snow.initial_velocity_min = 0.15
	_snow.initial_velocity_max = 0.5
	_snow.scale_amount_min = 0.6
	_snow.scale_amount_max = 1.3
	_snow.color = Color(0.9, 0.97, 1.0, 0.75)
	var snow_mesh := SphereMesh.new()
	snow_mesh.radius = 0.045
	snow_mesh.height = 0.09
	snow_mesh.radial_segments = 6
	snow_mesh.rings = 4
	snow_mesh.material = MeshBuilder.mat(Color(0.9, 0.97, 1.0, 0.8))
	_snow.mesh = snow_mesh
	add_child(_snow)


func _spawn_ambient_fish(zone: int, rng: RandomNumberGenerator) -> void:
	var colors: Array[Color] = [Color(1.0, 0.6, 0.25), Color(1.0, 0.5, 0.75), Color(1.0, 0.85, 0.35), Color(0.5, 0.9, 1.0)]
	for i: int in range(6):
		var fish := Node3D.new()
		add_child(fish)
		var col: Color = colors[rng.randi_range(0, colors.size() - 1)]
		var m := MeshBuilder.mat(col, 0.25)
		MeshBuilder.sphere(fish, Vector3.ZERO, 0.3, m, Vector3(0.8, 0.75, 1.35))
		MeshBuilder.box(fish, Vector3(0, 0, 0.42), Vector3(0.05, 0.45, 0.35), m)
		_ambient_fish.append({
			"node": fish,
			"cx": ZONE_W3 * float(zone) + rng.randf_range(40.0, 180.0),
			"cz": rng.randf_range(-60.0, 60.0),
			"r": rng.randf_range(7.0, 16.0),
			"speed": rng.randf_range(0.25, 0.6) * (1.0 if rng.randf() > 0.5 else -1.0),
			"phase": rng.randf_range(0.0, TAU),
			"y": rng.randf_range(2.0, 5.0),
		})


func _pick_plot(zone_x0: float, rng: RandomNumberGenerator) -> Vector4:
	var picked := Vector4.ZERO
	var found: bool = false
	for pv: Vector4 in TerrainHeight.FIELD_PLOTS:
		if pv.x >= zone_x0 and pv.x < zone_x0 + ZONE_W3:
			found = true
			if rng.randf() < 0.35:
				picked = pv
	if found and picked.w <= 0.0:
		for pv2: Vector4 in TerrainHeight.FIELD_PLOTS:
			if pv2.x >= zone_x0 and pv2.x < zone_x0 + ZONE_W3:
				return pv2
	return picked


func _generate_flowers() -> void:
	var reserved: Array[Vector3] = [CONVERTER3, SPAWN3]
	for sp: Vector3 in TerrainHeight.SHOP_POSITIONS:
		reserved.append(sp)
	for pos: Vector3 in NPC_POS3.values():
		reserved.append(pos)
	var rng := RandomNumberGenerator.new()
	for z: int in range(GameData.ZONE_COUNT):
		rng.seed = 1000 + z * 777
		var zone_x0: float = ZONE_W3 * float(z)
		var placed: int = 0
		var guard: int = 0
		while placed < 44 and guard < 460:
			guard += 1
			var cx: float = rng.randf_range(zone_x0 + 22.0, zone_x0 + ZONE_W3 - 22.0)
			var cz: float = rng.randf_range(-68.0, 68.0)
			# Большинство цветов растёт на приподнятых полях-плато.
			if rng.randf() < 0.72:
				var plot_v: Vector4 = _pick_plot(zone_x0, rng)
				if plot_v.w > 0.0:
					cx = plot_v.x + rng.randf_range(-plot_v.z * 0.55, plot_v.z * 0.55)
					cz = plot_v.y + rng.randf_range(-plot_v.w * 0.55, plot_v.w * 0.55)
			var cluster_size: int = rng.randi_range(7, 10)
			for i: int in range(cluster_size):
				var pos := Vector3(
					clampf(cx + rng.randf_range(-9.0, 9.0), zone_x0 + 8.0, zone_x0 + ZONE_W3 - 8.0), 0,
					clampf(cz + rng.randf_range(-7.0, 7.0), -PLAY_Z + 4.0, PLAY_Z - 4.0))
				var blocked: bool = false
				for rp: Vector3 in reserved:
					if pos.distance_to(rp) < 13.0:
						blocked = true
						break
				if blocked:
					continue
				var flower = Flower3DScript.new()
				add_child(flower)
				flower.setup(z, pos, rng.randi_range(0, 100000))
				flower.orb_spawned.connect(_on_orb_spawned)
				flower.flower_died.connect(_on_flower_died)
				placed += 1


# ---------------------------------- Стая -------------------------------------

func _sync_helpers() -> void:
	var desired_normal: int = GameState.helper_count
	var desired_golden: int = GameState.golden_helper_count
	var want: int = desired_normal + desired_golden
	while _helpers.size() < want:
		var idx: int = _helpers.size()
		var golden: bool = idx >= desired_normal
		var helper = Helper3DScript.new()
		add_child(helper)
		helper.add_to_group("helpers")
		helper.setup(player, idx, golden)
		helper.bond_gained.connect(_on_helper_bond)
		_helpers.append(helper)
	while _helpers.size() > want:
		var extra: Node3D = _helpers[_helpers.size() - 1]
		_helpers.remove_at(_helpers.size() - 1)
		extra.queue_free()
	for i: int in range(_helpers.size()):
		var want_golden: bool = i >= desired_normal
		if bool(_helpers[i].get("is_golden")) != want_golden:
			_helpers[i].set("is_golden", want_golden)
			_helpers[i].call("set_golden_visual")


func _on_stats_changed() -> void:
	_sync_helpers()
	if converter != null and converter.has_method("refresh_cells"):
		converter.call("refresh_cells", GameState.helper_count + GameState.golden_helper_count, GameState.helper_count, GameState.golden_helper_count)


func _on_helper_bond(idx: int) -> void:
	GameState.add_helper_bond(idx)


# ------------------------------- События мира --------------------------------

func _on_orb_spawned(from_pos: Vector3, ptype: String) -> void:
	var orb = Orb3DScript.new()
	add_child(orb)
	orb.setup(from_pos, ptype, player)
	orb.arrived.connect(_on_orb_arrived)


func _on_orb_arrived(ptype: String, _at_pos: Vector3) -> void:
	if ptype == "bonus":
		if randf() < 0.3:
			GameState.pearls += 1
			hud.show_toast("Золотой токен: +1 жемчуг!")
		else:
			var bonus_shells: int = 20 + GameState.level * 5
			GameState.shells += bonus_shells
			hud.show_toast("Золотой токен: +%s ракушек!" % GameData.fmt(bonus_shells))
		GameState.stats_changed.emit()
		Sound.play_coin()
		return
	var added: int = GameState.add_plankton(ptype, 1)
	if added > 0:
		GameState.add_xp(2)
		if GameState.quest_can_complete() and not _was_quest_completable:
			hud.show_toast("Квест выполнен! Вернись к квестодателю (знак ?).")
			Sound.play_quest()
	_was_quest_completable = GameState.quest_can_complete()


func _on_flower_died(_flower: Node3D) -> void:
	_combo += 1
	_combo_timer = 3.0
	if _combo in [10, 20, 35, 50, 75, 100]:
		var bonus: int = _combo * 2
		GameState.shells += bonus
		GameState.stats_changed.emit()
		hud.show_toast("Комбо x%d! +%s ракушек" % [_combo, GameData.fmt(bonus)])
		Sound.play_sparkle()


func _on_converted(units: int, shells_gained: int) -> void:
	_convert_buffer_shells += shells_gained
	_convert_buffer_t += 0.001 * float(units)


func _on_level_up(new_level: int) -> void:
	_cam_shake = 0.5
	for z: int in range(GameData.ZONE_COUNT):
		if int(GameData.ZONES[z]["req_level"]) == new_level and z > 0:
			hud.show_toast("Открыта новая зона: %s!" % String(GameData.ZONES[z]["name"]))
			break


func _on_quest_completed(_quest: Dictionary, rs: int, rp: int, rxp: int) -> void:
	Sound.play_quest()
	var parts: Array[String] = []
	if rs > 0:
		parts.append("+%s ракушек" % GameData.fmt(rs))
	if rp > 0:
		parts.append("+%d жемчуга" % rp)
	if rxp > 0:
		parts.append("+%s опыта" % GameData.fmt(rxp))
	hud.show_toast("Квест выполнен! " + "  •  ".join(PackedStringArray(parts)))
	GameState.save_game(player.global_position)


# ------------------------------ Взаимодействие -------------------------------

func _nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_dist: float = 1e9
	for npc_id: String in _npc_nodes.keys():
		var npc: Node3D = _npc_nodes[npc_id]
		var d: float = player.global_position.distance_to(npc.global_position)
		if d < best_dist:
			best_dist = d
			best = {"kind": "npc", "id": String(npc_id), "dist": d}
	for stand: Node3D in _shop_stands:
		var d_shop: float = player.global_position.distance_to(stand.global_position)
		if d_shop < best_dist:
			best_dist = d_shop
			best = {"kind": "shop", "id": "", "dist": d_shop}
	return best


func _do_interact() -> void:
	if hud.is_dialog_open() or shop_ui.is_open():
		return
	var near: Dictionary = _nearest_interactable()
	if near.is_empty():
		return
	var dist: float = float(near.get("dist", 1e9))
	var max_dist: float = 6.5 if String(near.get("kind", "")) == "shop" else 5.5
	if dist > max_dist:
		return
	if String(near.get("kind", "")) == "shop":
		shop_ui.open_shop()
	else:
		_open_npc_dialog(String(near.get("id", "turtle")))


func _open_npc_dialog(npc_id: String) -> void:
	_dialog_npc = npc_id
	var info: Dictionary = GameData.NPC_INFO.get(npc_id, {})
	var npc_name: String = String(info.get("name", npc_id))
	var greeting: String = String(GREETINGS.get(npc_id, "Привет!"))
	Sound.play_click()
	if GameState.quest_is_from(npc_id):
		var q: Dictionary = GameState.quest_data
		if GameState.quest_can_complete():
			_dialog_mode = "complete"
			var text: String = greeting + "\n\nТы справился: «%s»\nНаграда: +%s ракушек, +%d жемчуга, +%s опыта." % [
				String(q.get("text", "")), GameData.fmt(int(q.get("reward_shells", 0))),
				int(q.get("reward_pearls", 0)), GameData.fmt(int(q.get("reward_xp", 0)))]
			hud.show_dialog(npc_name, text, "Сдать квест")
		else:
			_dialog_mode = "info"
			var target: int = GameState.quest_target()
			var prog_text: String = "%d / %d" % [int(GameState.quest_progress), target]
			if String(q.get("kind", "")) == "convert":
				prog_text = "%s / %s" % [GameData.fmt(int(GameState.quest_progress)), GameData.fmt(target)]
			hud.show_dialog(npc_name, greeting + "\n\nТвой квест: «%s»\nПрогресс: %s" % [String(q.get("text", "")), prog_text], "")
	elif GameState.has_active_quest():
		_dialog_mode = "info"
		var other_name: String = String(GameData.NPC_INFO.get(GameState.quest_npc, {}).get("name", "другой обитатель"))
		hud.show_dialog(npc_name, greeting + "\n\nСначала закончи квест от %s, а потом возвращайся!" % other_name, "")
	else:
		_dialog_mode = "take"
		var q2: Dictionary = GameState.npc_next_quest(npc_id)
		var text2: String = greeting + "\n\nКвест: «%s»\nНаграда: +%s ракушек, +%d жемчуга, +%s опыта." % [
			String(q2.get("text", "")), GameData.fmt(int(q2.get("reward_shells", 0))),
			int(q2.get("reward_pearls", 0)), GameData.fmt(int(q2.get("reward_xp", 0)))]
		hud.show_dialog(npc_name, text2, "Взять квест")


func _on_dialog_action() -> void:
	if _dialog_mode == "take" and _dialog_npc != "":
		GameState.accept_quest(_dialog_npc)
		Sound.play_quest()
		hud.show_toast("Квест принят! Следи за трекером справа вверху.")
		hud.hide_dialog()
	elif _dialog_mode == "complete":
		GameState.complete_quest()
		hud.hide_dialog()
	_dialog_mode = ""


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.physical_keycode == KEY_TAB:
			# Tab ловим до GUI, чтобы фокус кнопок не перехватывал клавишу.
			if shop_ui != null:
				if shop_ui.is_open():
					shop_ui.close_shop()
				else:
					shop_ui.open_shop()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo:
			if k.physical_keycode == KEY_ESCAPE:
				if shop_ui.is_open():
					shop_ui.close_shop()
				elif hud.has_method("is_menu_open") and hud.is_menu_open():
					hud.close_menu()
				elif hud.is_dialog_open():
					hud.hide_dialog()
				elif hud.has_method("toggle_menu"):
					hud.toggle_menu()
			elif k.physical_keycode == KEY_P:
				if not shop_ui.is_open() and hud.has_method("toggle_menu"):
					hud.toggle_menu()
			elif k.physical_keycode == KEY_E or k.physical_keycode == KEY_F or k.physical_keycode == KEY_ENTER:
				if hud.is_dialog_open():
					_on_dialog_action()
				else:
					_do_interact()
			elif k.physical_keycode == KEY_B or k.physical_keycode == KEY_G:
				# Магазин открывается из любого места мира.
				if shop_ui.is_open():
					shop_ui.close_shop()
				else:
					shop_ui.open_shop()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			_cam_yaw -= mm.relative.x * 0.005
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.003, -1.15, -0.12)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		var view_w: float = get_viewport().get_visible_rect().size.x
		if sd.position.x > view_w * 0.3:
			_cam_yaw -= sd.relative.x * 0.006
			_cam_pitch = clampf(_cam_pitch - sd.relative.y * 0.004, -1.15, -0.12)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.5, 7.0, 22.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.5, 7.0, 22.0)


func _manual_save() -> void:
	GameState.save_game(player.global_position)
	Sound.play_coin()
	hud.show_toast("Игра сохранена!")


func _toggle_shadows() -> void:
	if _sun != null:
		_sun.shadow_enabled = not _sun.shadow_enabled
		hud.show_toast("Тени: " + ("вкл" if _sun.shadow_enabled else "выкл"))
		Sound.play_click()


func _reset_game() -> void:
	GameState.reset_all()
	player.global_position = _ground_pos(SPAWN3)
	player.velocity = Vector3.ZERO
	for gate: Node in get_tree().get_nodes_in_group("gates"):
		if gate.has_method("refresh"):
			gate.call("refresh")
	_sync_helpers()
	GameState.save_game(player.global_position)
	hud.show_toast("Сохранение сброшено. Начинаем с чистого листа!")


# --------------------------------- Цикл --------------------------------------

func _physics_process(_delta: float) -> void:
	if player != null:
		player.set("cam_yaw", _cam_yaw)
	if hud != null and player != null:
		player.set("touch_vector", hud.get_joy_vector())


func _process(delta: float) -> void:
	_time += delta

	# Зажатый инструмент: Space / ЛКМ / экранная кнопка — рыбки бьют быстрее.
	var tool_now: bool = false
	if hud != null and not hud.is_dialog_open() and not shop_ui.is_open():
		tool_now = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or hud.is_tool_held()
	if GameState.tool_active != tool_now:
		GameState.tool_active = tool_now
		if hud != null and hud.has_method("set_tool_active"):
			hud.set_tool_active(tool_now)

	# Комбо за быстрые сборы.
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
	if _cam_shake > 0.0:
		_cam_shake = maxf(_cam_shake - delta * 1.6, 0.0)

	# Камера следует за игроком.
	if _rig != null and player != null:
		var target_pos: Vector3 = player.global_position + Vector3(0, 1.6, 0)
		_rig.global_position = _rig.global_position.lerp(target_pos, clampf(delta * 6.0, 0.0, 1.0))
		_rig.rotation.y = _cam_yaw
		_pitch.rotation.x = _cam_pitch
		_camera.position.z = lerpf(_camera.position.z, _cam_dist, clampf(delta * 8.0, 0.0, 1.0))
		if _pitch != null:
			_pitch.position = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _cam_shake * 0.22
	if _surface_mat != null:
		_surface_mat.uv1_offset = Vector3(fmod(_time * 0.011, 1.0), fmod(_time * 0.007, 1.0), 0.0)
	if _surface_mat2 != null:
		_surface_mat2.uv1_offset = Vector3(fmod(-_time * 0.006, 1.0), fmod(_time * 0.004, 1.0), 0.0)
	if _snow != null and player != null:
		_snow.global_position = player.global_position + Vector3(0, 4.0, 0)

	# Смена зоны: баннер и цвет воды.
	if player != null:
		var z: int = _zone_at(player.global_position.x)
		if z != _current_zone:
			_current_zone = z
			hud.show_zone(String(GameData.ZONES[z]["name"]))
		if _env != null:
			var water_target: Color = WATER_COLORS[z]
			_env.fog_light_color = _env.fog_light_color.lerp(water_target.lightened(0.3), clampf(delta * 0.8, 0.0, 1.0))
			if _sky_mat != null:
				_sky_mat.sky_top_color = _sky_mat.sky_top_color.lerp(SKY_TOPS[z], clampf(delta * 0.8, 0.0, 1.0))
				_sky_mat.sky_horizon_color = _sky_mat.sky_horizon_color.lerp(SKY_HORIZONS[z], clampf(delta * 0.8, 0.0, 1.0))
				_sky_mat.ground_horizon_color = _sky_mat.ground_horizon_color.lerp(SKY_GROUNDS[z], clampf(delta * 0.8, 0.0, 1.0))
				_sky_mat.ground_bottom_color = _sky_mat.ground_bottom_color.lerp(SKY_GROUNDS[z].darkened(0.55), clampf(delta * 0.8, 0.0, 1.0))
			_env.fog_density = lerpf(_env.fog_density, FOG_DENS[z], clampf(delta * 0.8, 0.0, 1.0))

	# Кит-силуэт медленно проплывает вдоль мира.
	if _whale != null:
		_whale.position.x += delta * 7.0
		if _whale.position.x > WORLD_X3 + 90.0:
			_whale.position.x = -90.0
			_whale.position.z = -64.0 if randf() > 0.5 else 64.0
		_whale.position.y = 15.0 + sin(_time * 0.5) * 1.6
		_whale.rotation.y = -PI * 0.5 + sin(_time * 1.6) * 0.06
		_whale.rotation.z = sin(_time * 1.6) * 0.05
	# Кристаллы у ворот покачиваются.
	for cd: Dictionary in _gate_crystals:
		var cn: Node3D = cd["n"]
		cn.rotation.y += delta * 1.5
		cn.position.y = float(cd["y"]) + sin(_time * 2.0 + cn.position.x * 0.1) * 0.25

	# Декоративные рыбки.
	for fish_data: Dictionary in _ambient_fish:
		var node: Node3D = fish_data["node"]
		var phase: float = float(fish_data["phase"]) + _time * float(fish_data["speed"])
		var r: float = float(fish_data["r"])
		var cx: float = float(fish_data["cx"])
		var cz: float = float(fish_data["cz"])
		var nx: float = cx + cos(phase) * r
		var nz: float = cz + sin(phase) * r
		node.position = Vector3(nx, TerrainHeight.height(nx, nz) + float(fish_data["y"]) + sin(_time * 1.7 + phase) * 0.3, nz)
		var dir_sign: float = 1.0 if float(fish_data["speed"]) > 0.0 else -1.0
		var vel := Vector3(-sin(phase) * dir_sign, 0, cos(phase) * dir_sign)
		node.rotation.y = atan2(-vel.x, -vel.z)

	# Подсказка взаимодействия.
	if hud != null and not hud.is_dialog_open() and not shop_ui.is_open():
		var near: Dictionary = _nearest_interactable()
		var prompt: String = ""
		if not near.is_empty():
			var dist: float = float(near.get("dist", 1e9))
			if String(near.get("kind", "")) == "shop" and dist <= 6.5:
				prompt = "E: Магазин"
			elif String(near.get("kind", "")) == "npc" and dist <= 5.5:
				var npc_id2: String = String(near.get("id", ""))
				var nm: String = String(GameData.NPC_INFO.get(npc_id2, {}).get("name", "NPC"))
				prompt = "E: %s" % nm
		hud.set_interact_prompt(prompt)

	# Стрелка-указатель.
	if _nav_root != null and player != null:
		var show_arrow: bool = false
		var arrow_target: Vector3 = Vector3.ZERO
		if GameState.backpack_full():
			show_arrow = true
			arrow_target = CONVERTER3
		elif GameState.has_active_quest() and GameState.quest_can_complete() and _npc_nodes.has(GameState.quest_npc):
			show_arrow = true
			arrow_target = (_npc_nodes[GameState.quest_npc] as Node3D).global_position
		_nav_root.visible = show_arrow
		if show_arrow:
			var to: Vector3 = arrow_target - player.global_position
			to.y = 0.0
			if to.length() > 7.0:
				_nav_root.global_position = player.global_position + Vector3(0, 2.6 + sin(_time * 5.0) * 0.18, 0) + to.normalized() * 3.4
				_nav_root.look_at(_nav_root.global_position + to.normalized(), Vector3.UP)
			else:
				_nav_root.visible = false

	# Отложенные тосты конвертера.
	if _convert_buffer_shells > 0:
		_convert_buffer_t += delta
		if _convert_buffer_t >= 1.2:
			hud.show_toast("Ракушечный улей: +%s ракушек" % GameData.fmt(_convert_buffer_shells))
			Sound.play_coin()
			_convert_buffer_shells = 0
			_convert_buffer_t = 0.0

	# Автосейв.
	_autosave_t += delta
	if _autosave_t >= 8.0:
		_autosave_t = 0.0
		if player != null:
			GameState.save_game(player.global_position)
