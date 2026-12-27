extends Node2D

## Coral Swarm Simulator — главный узел мира.
## Собирает океан: 5 зон, поля морских цветов, ворота, NPC, конвертер,
## магазин, медуз, стаю рыбок-помощников, камеру и сохранения.

const FlowerScript: Script = preload("res://scripts/flower.gd")
const HelperScript: Script = preload("res://scripts/helper.gd")
const OrbScript: Script = preload("res://scripts/orb.gd")
const NpcScript: Script = preload("res://scripts/npc.gd")
const GateScript: Script = preload("res://scripts/gate.gd")
const ConverterScript: Script = preload("res://scripts/converter.gd")
const ShopStandScript: Script = preload("res://scripts/shop_stand.gd")
const JellyfishScript: Script = preload("res://scripts/jellyfish.gd")
const BackgroundScript: Script = preload("res://scripts/background.gd")
const PlayerScript: Script = preload("res://scripts/player.gd")
const HudScript: Script = preload("res://scripts/hud.gd")
const ShopUiScript: Script = preload("res://scripts/shop_ui.gd")
const NavArrowScript: Script = preload("res://scripts/nav_arrow.gd")

const SPAWN_POS: Vector2 = Vector2(760, 770)
const CONVERTER_POS: Vector2 = Vector2(400, 790)
const SHOP_POS: Vector2 = Vector2(1080, 420)
const NPC_POSITIONS: Dictionary = {
	"turtle": Vector2(1980, 770),
	"octopus": Vector2(4380, 770),
	"crab": Vector2(6780, 770),
	"angler": Vector2(9180, 770),
	"shrimp": Vector2(11580, 770),
}
const GREETINGS: Dictionary = {
	"turtle": "Здравствуй, собиратель! Я старая Тортила и видела этот риф ещё маленькой черепашкой. Помогу тебе освоиться — бери квест!",
	"octopus": "О-хо-хо! Восемь щупалец, а дел невпроворот. У меня как раз есть работёнка в Лесу келпа!",
	"crab": "Кратос, гроза коралловых садов! Клешни чешутся от нетерпения. Есть дело?",
	"angler": "Не пугайся моего фонарика. В глубине темно, зато планктон светится сам. Поможешь?",
	"shrimp": "Вулканолог Вулка на связи! Горячие гейзеры кипят, а магмовый планктон сам в руки просится!",
}

var player
var camera: Camera2D
var hud
var shop_ui
var converter
var nav_arrow

var _helpers: Array[Node2D] = []
var _npc_nodes: Dictionary = {}
var _current_zone: int = -1
var _autosave_t: float = 0.0
var _convert_buffer_shells: int = 0
var _convert_buffer_t: float = 0.0
var _was_quest_completable: bool = false
var _dialog_npc: String = ""
var _dialog_mode: String = ""
var _is_new_game: bool = false


func _ready() -> void:
	y_sort_enabled = true
	var saved_pos: Variant = GameState.load_game()
	_is_new_game = saved_pos == null
	var start_pos: Vector2 = saved_pos if saved_pos is Vector2 else SPAWN_POS

	# Фон рисуется первым (z_index = -100).
	var background = BackgroundScript.new()
	add_child(background)

	# Камера.
	camera = Camera2D.new()
	add_child(camera)
	camera.position = start_pos
	camera.make_current()
	_apply_camera_zoom()
	background.set("camera", camera)

	# Игрок.
	player = PlayerScript.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	player.add_child(shape)
	player.global_position = start_pos
	add_child(player)

	# Конвертер и магазин-прилавок.
	converter = ConverterScript.new()
	converter.global_position = CONVERTER_POS
	converter.set("player", player)
	add_child(converter)
	converter.converted.connect(_on_converted)
	_add_sparkles(converter)

	var shop_stand = ShopStandScript.new()
	shop_stand.global_position = SHOP_POS
	add_child(shop_stand)
	_make_world_label(shop_stand, "МАГАЗИН", Vector2(-200, -92), 24, Color(1.0, 0.85, 0.4))

	# NPC по зонам.
	for npc_id: String in NPC_POSITIONS.keys():
		var npc = NpcScript.new()
		add_child(npc)
		npc.setup(String(npc_id), NPC_POSITIONS[npc_id])
		_npc_nodes[String(npc_id)] = npc

	# Ворота между зонами.
	for z: int in range(GameData.ZONE_COUNT - 1):
		var gate = GateScript.new()
		add_child(gate)
		gate.setup(Vector2(GameData.ZONE_W * float(z + 1), 750), z)
		gate.add_to_group("gates")

	# Поля морских цветов.
	_generate_flowers()

	# Медузы со второй зоны.
	for z: int in range(1, GameData.ZONE_COUNT):
		var jelly = JellyfishScript.new()
		add_child(jelly)
		var anchor: Vector2 = Vector2(GameData.ZONE_W * float(z) + 1200.0, 500.0 + float(z * 130 % 500))
		jelly.setup(player, anchor, z * 7 + 3)

	# Таблички зон у входа.
	for z: int in range(GameData.ZONE_COUNT):
		var zone: Dictionary = GameData.ZONES[z]
		var holder := Node2D.new()
		holder.position = Vector2(GameData.ZONE_W * float(z) + 170.0, 150)
		add_child(holder)
		var txt: String = String(zone["name"])
		if int(zone["req_level"]) > 1:
			txt += "  (ур. %d)" % int(zone["req_level"])
		_make_world_label(holder, txt, Vector2(-200, -20), 22, Color(1, 1, 1))

	# Стрелка-указатель.
	nav_arrow = NavArrowScript.new()
	nav_arrow.set("follow_node", player)
	add_child(nav_arrow)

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

	_current_zone = GameData.zone_at_x(player.global_position.x)
	hud.show_zone(String(GameData.ZONES[_current_zone]["name"]))
	if _is_new_game:
		hud.show_toast("Собирай планктон с морских цветов рядом с рыбками!")
		await get_tree().create_timer(3.0).timeout
		hud.show_toast("Квесты даёт Черепаха Тортила — ищи знак «!» на востоке рифа.")


func _apply_camera_zoom() -> void:
	var view: Vector2 = get_viewport_rect().size
	var z: float = 1.0
	if view.x < 1100.0:
		z = 0.8
	if view.x < 760.0:
		z = 0.62
	camera.zoom = Vector2(z, z)


func _make_world_label(parent: Node2D, text: String, offset: Vector2, font_size: int, color: Color) -> Label:
	var l: Label = UiStyle.make_label(text, font_size, color)
	l.position = offset
	l.size = Vector2(400, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _add_sparkles(parent: Node2D) -> void:
	var p := CPUParticles2D.new()
	p.amount = 22
	p.lifetime = 2.2
	p.direction = Vector2(0, -1)
	p.spread = 40.0
	p.gravity = Vector2(0, -18)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 36.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = Color(1.0, 0.88, 0.45, 0.85)
	p.position = Vector2(0, -96)
	parent.add_child(p)


func _generate_flowers() -> void:
	var reserved: Array[Vector2] = [CONVERTER_POS, SHOP_POS, SPAWN_POS]
	for pos: Vector2 in NPC_POSITIONS.values():
		reserved.append(pos)
	var rng := RandomNumberGenerator.new()
	for z: int in range(GameData.ZONE_COUNT):
		rng.seed = 1000 + z * 777
		var zone_x0: float = GameData.ZONE_W * float(z)
		var placed: int = 0
		var guard: int = 0
		while placed < 30 and guard < 400:
			guard += 1
			var cx: float = rng.randf_range(zone_x0 + 300.0, zone_x0 + GameData.ZONE_W - 300.0)
			var cy: float = rng.randf_range(240.0, 1260.0)
			var cluster_size: int = rng.randi_range(4, 6)
			for i: int in range(cluster_size):
				var pos: Vector2 = Vector2(
					cx + rng.randf_range(-130.0, 130.0),
					cy + rng.randf_range(-100.0, 100.0)
				)
				pos.x = clampf(pos.x, zone_x0 + 120.0, zone_x0 + GameData.ZONE_W - 120.0)
				pos.y = clampf(pos.y, 140.0, 1360.0)
				var blocked: bool = false
				for rp: Vector2 in reserved:
					if pos.distance_to(rp) < 210.0:
						blocked = true
						break
				if blocked:
					continue
				var flower = FlowerScript.new()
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
		var helper = HelperScript.new()
		add_child(helper)
		helper.add_to_group("helpers")
		helper.setup(player, idx, golden)
		_helpers.append(helper)
	while _helpers.size() > want:
		var extra: Node2D = _helpers[_helpers.size() - 1]
		_helpers.remove_at(_helpers.size() - 1)
		extra.queue_free()
	# Перекрашиваем хвосты в золотые при необходимости.
	for i: int in range(_helpers.size()):
		var want_golden: bool = i >= desired_normal
		if bool(_helpers[i].get("is_golden")) != want_golden:
			_helpers[i].set("is_golden", want_golden)


func _on_stats_changed() -> void:
	_sync_helpers()


# ------------------------------- События мира --------------------------------

func _on_orb_spawned(from_pos: Vector2, ptype: String) -> void:
	var orb = OrbScript.new()
	add_child(orb)
	orb.setup(from_pos, ptype, player)
	orb.arrived.connect(_on_orb_arrived)


func _on_orb_arrived(ptype: String, _at_pos: Vector2) -> void:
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
		var npc: Node2D = _npc_nodes[npc_id]
		var d: float = player.global_position.distance_to(npc.global_position)
		if d < best_dist:
			best_dist = d
			best = {"kind": "npc", "id": String(npc_id), "dist": d}
	var d_shop: float = player.global_position.distance_to(SHOP_POS)
	if d_shop < best_dist:
		best = {"kind": "shop", "id": "", "dist": d_shop}
	return best


func _do_interact() -> void:
	if hud.is_dialog_open() or shop_ui.is_open():
		return
	var near: Dictionary = _nearest_interactable()
	if near.is_empty():
		return
	var dist: float = float(near.get("dist", 1e9))
	var max_dist: float = 210.0 if String(near.get("kind", "")) == "shop" else 185.0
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
			elif k.physical_keycode == KEY_B:
				if shop_ui.is_open():
					shop_ui.close_shop()
				else:
					shop_ui.open_shop()


func _manual_save() -> void:
	GameState.save_game(player.global_position)
	Sound.play_coin()
	hud.show_toast("Игра сохранена!")


func _reset_game() -> void:
	GameState.reset_all()
	player.global_position = SPAWN_POS
	player.velocity = Vector2.ZERO
	for gate: Node in get_tree().get_nodes_in_group("gates"):
		if gate.has_method("refresh"):
			gate.call("refresh")
	_sync_helpers()
	GameState.save_game(player.global_position)
	hud.show_toast("Сохранение сброшено. Начинаем с чистого листа!")


# --------------------------------- Цикл --------------------------------------

func _process(delta: float) -> void:
	# Камера плавно следует за игроком.
	if camera != null and player != null:
		camera.global_position = camera.global_position.lerp(player.global_position, clampf(delta * 6.0, 0.0, 1.0))

	# Джойстик из HUD -> игрок.
	if hud != null and player != null:
		player.set("touch_vector", hud.get_joy_vector())

	# Смена зоны.
	if player != null:
		var z: int = GameData.zone_at_x(player.global_position.x)
		if z != _current_zone:
			_current_zone = z
			hud.show_zone(String(GameData.ZONES[z]["name"]))

	# Подсказка взаимодействия.
	if hud != null and not hud.is_dialog_open() and not shop_ui.is_open():
		var near: Dictionary = _nearest_interactable()
		var prompt: String = ""
		if not near.is_empty():
			var dist: float = float(near.get("dist", 1e9))
			if String(near.get("kind", "")) == "shop" and dist <= 210.0:
				prompt = "E: Магазин"
			elif String(near.get("kind", "")) == "npc" and dist <= 185.0:
				var npc_id2: String = String(near.get("id", ""))
				var nm: String = String(GameData.NPC_INFO.get(npc_id2, {}).get("name", "NPC"))
				prompt = "E: %s" % nm
		hud.set_interact_prompt(prompt)

	# Стрелка-указатель.
	if nav_arrow != null and player != null:
		if GameState.backpack_full():
			nav_arrow.set("target_pos", CONVERTER_POS)
			nav_arrow.set("is_active", true)
		elif GameState.has_active_quest() and GameState.quest_can_complete() and _npc_nodes.has(GameState.quest_npc):
			var npc_node: Node2D = _npc_nodes[GameState.quest_npc]
			nav_arrow.set("target_pos", npc_node.global_position)
			nav_arrow.set("is_active", true)
		else:
			nav_arrow.set("is_active", false)

	# Отложенные тосты конвертера.
	if _convert_buffer_shells > 0:
		_convert_buffer_t += delta
		if _convert_buffer_t >= 1.2:
			hud.show_toast("Конвертер: +%s ракушек" % GameData.fmt(_convert_buffer_shells))
			Sound.play_coin()
			_convert_buffer_shells = 0
			_convert_buffer_t = 0.0

	# Автосейв.
	_autosave_t += delta
	if _autosave_t >= 8.0:
		_autosave_t = 0.0
		if player != null:
			GameState.save_game(player.global_position)
