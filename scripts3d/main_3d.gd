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
var _current_zone: int = -1
var _autosave_t: float = 0.0
var _convert_buffer_shells: int = 0
var _convert_buffer_t: float = 0.0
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
	_build_light_rays()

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
	_camera.far = 600.0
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
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = WATER_COLORS[0]
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.55, 0.82, 0.96)
	_env.ambient_light_energy = 0.9
	_env.fog_enabled = true
	_env.fog_light_color = WATER_COLORS[0].lightened(0.25)
	_env.fog_density = 0.011
	we.environment = _env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 12)
	sun.light_color = Color(0.92, 1.0, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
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
		for i: int in range(52):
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
	MeshBuilder.ground_plane(self, Vector3(WORLD_X3 * 0.5, -4.5, 0), Vector2(WORLD_X3 + 600.0, 800.0), MeshBuilder.mat(Color(0.03, 0.12, 0.22)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = 3.5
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
			_quad(st, Vector3(x0, h00, z0), Vector3(x0 + step, h10, z0), Vector3(x0, h01, z0 + step), Vector3(x0 + step, h11, z0 + step), base_col, ix2, iz2)
	var terrain_mesh: ArrayMesh = st.commit()
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 0.95
	terrain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
		st.add_vertex(v)


func _spawn_decor(pos: Vector3, kind: String, rng: RandomNumberGenerator) -> void:
	pos = _ground_pos(pos)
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


func _build_light_rays() -> void:
	var rays := Node3D.new()
	add_child(rays)
	var x: float = 30.0
	while x < WORLD_X3:
		MeshBuilder.box(rays, Vector3(x, 26.0, -30.0 + fmod(x * 0.7, 60.0)), Vector3(5.0, 55.0, 0.15), MeshBuilder.ray_mat(), Vector3(0, 20, 16))
		x += 85.0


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
		while placed < 30 and guard < 300:
			guard += 1
			var cx: float = rng.randf_range(zone_x0 + 22.0, zone_x0 + ZONE_W3 - 22.0)
			var cz: float = rng.randf_range(-68.0, 68.0)
			var cluster_size: int = rng.randi_range(5, 7)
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
	var added: int = GameState.add_plankton(ptype, 1)
	if added > 0:
		GameState.add_xp(2)
		if GameState.quest_can_complete() and not _was_quest_completable:
			hud.show_toast("Квест выполнен! Вернись к квестодателю (знак ?).")
			Sound.play_quest()
	_was_quest_completable = GameState.quest_can_complete()


func _on_converted(units: int, shells_gained: int) -> void:
	_convert_buffer_shells += shells_gained
	_convert_buffer_t += 0.001 * float(units)


func _on_level_up(new_level: int) -> void:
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
				elif hud.is_dialog_open():
					hud.hide_dialog()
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

	# Камера следует за игроком.
	if _rig != null and player != null:
		var target_pos: Vector3 = player.global_position + Vector3(0, 1.6, 0)
		_rig.global_position = _rig.global_position.lerp(target_pos, clampf(delta * 6.0, 0.0, 1.0))
		_rig.rotation.y = _cam_yaw
		_pitch.rotation.x = _cam_pitch
		_camera.position.z = lerpf(_camera.position.z, _cam_dist, clampf(delta * 8.0, 0.0, 1.0))

	# Смена зоны: баннер и цвет воды.
	if player != null:
		var z: int = _zone_at(player.global_position.x)
		if z != _current_zone:
			_current_zone = z
			hud.show_zone(String(GameData.ZONES[z]["name"]))
		if _env != null:
			var water_target: Color = WATER_COLORS[z]
			_env.background_color = _env.background_color.lerp(water_target, clampf(delta * 0.8, 0.0, 1.0))
			_env.fog_light_color = _env.fog_light_color.lerp(water_target.lightened(0.3), clampf(delta * 0.8, 0.0, 1.0))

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
