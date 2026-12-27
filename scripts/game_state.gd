extends Node

## Автолоад GameState: валюта, уровень, инвентарь планктона, улучшения,
## активный квест, бусты и сохранение в user://save.json.

signal stats_changed
signal plankton_changed
signal level_up(new_level: int)
signal quest_changed
signal quest_completed(quest: Dictionary, reward_shells: int, reward_pearls: int, reward_xp: int)
signal helper_bond_changed

const SAVE_PATH: String = "user://coral_swarm_save.json"

var shells: int = 0
var pearls: int = 0
var level: int = 1
var xp: int = 0

var plankton: Dictionary = {} # type -> int

var tool_tier: int = 0
var backpack_tier: int = 0
var fin_tier: int = 0
var helper_count: int = GameData.START_HELPERS
var golden_helper_count: int = 0

var total_collected: int = 0
var total_converted_shells: int = 0

var sound_on: bool = true

## Зажата ли кнопка инструмента игроком (Space / ЛКМ / экранная кнопка) —
## рыбки в этом режиме собирают заметно быстрее, как в Bee Swarm.
var tool_active: bool = false

## Bond-опыт рыбок (по индексу слота: сначала обычные, потом золотые).
var helper_bond: Array[int] = []

var boost_shells_until: float = 0.0
var boost_xp_until: float = 0.0

# Активный квест (один за раз, как в Bee Swarm).
var quest_npc: String = ""
var quest_index: int = 0 # индекс внутри цепочки NPC
var quest_repeat: int = 0 # сколько повторяемых квестов уже взято
var quest_data: Dictionary = {}
var quest_progress: float = 0.0
var npc_next_index: Dictionary = {} # npc_id -> следующий индекс цепочки


func _ready() -> void:
	_reset_plankton()


func _reset_plankton() -> void:
	plankton.clear()
	for t: String in GameData.PLANKTON_TYPES:
		plankton[t] = 0


# ------------------------- Производные характеристики -------------------------

func backpack_capacity() -> int:
	return int(GameData.BACKPACKS[backpack_tier]["capacity"])


func tool_power() -> int:
	return int(GameData.TOOLS[tool_tier]["power"])


func fin_mult() -> float:
	return float(GameData.FINS[fin_tier]["mult"])


func collect_radius() -> float:
	return 300.0 + float(tool_tier) * 18.0


## Радиус сбора в 3D-мире (метры): рыбки собирают цветы вокруг дайвера.
func collect_radius_3d() -> float:
	return 9.0 + float(tool_tier) * 0.7


func plankton_total() -> int:
	var s: int = 0
	for t: String in GameData.PLANKTON_TYPES:
		s += int(plankton.get(t, 0))
	return s


func backpack_full() -> bool:
	return plankton_total() >= backpack_capacity()


func shells_mult() -> float:
	return 2.0 if Time.get_unix_time_from_system() < boost_shells_until else 1.0


func xp_mult() -> float:
	return 2.0 if Time.get_unix_time_from_system() < boost_xp_until else 1.0


func boost_seconds_left() -> float:
	var now: float = Time.get_unix_time_from_system()
	return maxf(boost_shells_until, boost_xp_until) - now


# ------------------------------- Валюта / опыт -------------------------------

func add_shells(n: int) -> void:
	if n == 0:
		return
	shells = maxi(shells + n, 0)
	stats_changed.emit()


func add_pearls(n: int) -> void:
	if n == 0:
		return
	pearls = maxi(pearls + n, 0)
	stats_changed.emit()


func spend_shells(n: int) -> bool:
	if shells < n:
		return false
	shells -= n
	stats_changed.emit()
	return true


func spend_pearls(n: int) -> bool:
	if pearls < n:
		return false
	pearls -= n
	stats_changed.emit()
	return true


func add_xp(n: int) -> void:
	if n <= 0:
		return
	xp += int(round(float(n) * xp_mult()))
	var guard: int = 0
	while xp >= GameData.xp_to_next(level) and guard < 50:
		xp -= GameData.xp_to_next(level)
		level += 1
		guard += 1
		pearls += 2
		level_up.emit(level)
	stats_changed.emit()


# --------------------------------- Планктон ---------------------------------

func add_plankton(ptype: String, amount: int = 1) -> int:
	if backpack_full():
		return 0
	var room: int = backpack_capacity() - plankton_total()
	var added: int = mini(room, amount)
	if added <= 0:
		return 0
	plankton[ptype] = int(plankton.get(ptype, 0)) + added
	total_collected += added
	plankton_changed.emit()
	_quest_on_collect(ptype, added)
	return added


## Конвертер: превращает до max_units планктона в ракушки.
## Возвращает [units, shells_gained].
func convert_plankton(max_units: int) -> Array:
	var units: int = 0
	var gained: int = 0
	# Идём по типам от младшего к старшему, чтобы игрок сначала избавлялся
	# от дешёвого планктона, а дорогой копился до полного бака.
	for i: int in range(GameData.PLANKTON_TYPES.size()):
		if units >= max_units:
			break
		var t: String = GameData.PLANKTON_TYPES[i]
		var have: int = int(plankton.get(t, 0))
		if have <= 0:
			continue
		var take: int = mini(have, max_units - units)
		plankton[t] = have - take
		units += take
		gained += take * GameData.PLANKTON_VALUES[i]
	if units > 0:
		gained = int(round(float(gained) * shells_mult()))
		shells += gained
		total_converted_shells += gained
		plankton_changed.emit()
		stats_changed.emit()
		_quest_on_convert(gained)
	return [units, gained]


# ---------------------------------- Покупки ---------------------------------

func buy_tool() -> bool:
	var next_tier: int = tool_tier + 1
	if next_tier >= GameData.TOOLS.size():
		return false
	var price: int = int(GameData.TOOLS[next_tier]["price"])
	if not spend_shells(price):
		return false
	tool_tier = next_tier
	stats_changed.emit()
	_quest_sync_static()
	return true


func buy_backpack() -> bool:
	var next_tier: int = backpack_tier + 1
	if next_tier >= GameData.BACKPACKS.size():
		return false
	var price: int = int(GameData.BACKPACKS[next_tier]["price"])
	if not spend_shells(price):
		return false
	backpack_tier = next_tier
	stats_changed.emit()
	_quest_sync_static()
	return true


func buy_fins() -> bool:
	var next_tier: int = fin_tier + 1
	if next_tier >= GameData.FINS.size():
		return false
	var price: int = int(GameData.FINS[next_tier]["price"])
	if not spend_shells(price):
		return false
	fin_tier = next_tier
	stats_changed.emit()
	_quest_sync_static()
	return true


func buy_helper() -> bool:
	var price: int = GameData.helper_price(helper_count)
	if price < 0 or not spend_shells(price):
		return false
	helper_count += 1
	_ensure_helper_slots()
	stats_changed.emit()
	_quest_sync_static()
	return true


func buy_golden_helper() -> bool:
	var price: int = GameData.golden_helper_price(golden_helper_count)
	if price < 0 or not spend_pearls(price):
		return false
	golden_helper_count += 1
	_ensure_helper_slots()
	stats_changed.emit()
	return true


func _ensure_helper_slots() -> void:
	var target: int = helper_count + golden_helper_count
	while helper_bond.size() < target:
		helper_bond.append(0)
	while helper_bond.size() > target:
		helper_bond.pop_back()


static func bond_needed(level: int) -> int:
	return int(18.0 * pow(float(maxi(level, 1)), 1.4))


func helper_level(idx: int) -> int:
	_ensure_helper_slots()
	if idx < 0 or idx >= helper_bond.size():
		return 1
	var rem: int = helper_bond[idx]
	var lvl: int = 1
	while lvl < 25 and rem >= bond_needed(lvl):
		rem -= bond_needed(lvl)
		lvl += 1
	return lvl


func helper_bond_progress(idx: int) -> float:
	_ensure_helper_slots()
	if idx < 0 or idx >= helper_bond.size():
		return 0.0
	var rem: int = helper_bond[idx]
	var lvl: int = 1
	while lvl < 25 and rem >= bond_needed(lvl):
		rem -= bond_needed(lvl)
		lvl += 1
	return float(rem) / float(maxi(bond_needed(lvl), 1))


func helper_power_mult(idx: int) -> float:
	return minf(1.0 + 0.12 * float(helper_level(idx) - 1), 3.4)


func add_helper_bond(idx: int, amount: int = 1) -> void:
	_ensure_helper_slots()
	if idx < 0 or idx >= helper_bond.size():
		return
	var before: int = helper_level(idx)
	helper_bond[idx] += amount
	helper_bond_changed.emit()
	if helper_level(idx) != before:
		stats_changed.emit()


func buy_boost(kind: String) -> bool:
	var now: float = Time.get_unix_time_from_system()
	match kind:
		"shells":
			if not spend_pearls(8):
				return false
			boost_shells_until = maxf(boost_shells_until, now) + 600.0
		"xp":
			if not spend_pearls(8):
				return false
			boost_xp_until = maxf(boost_xp_until, now) + 600.0
		"all":
			if not spend_pearls(15):
				return false
			boost_shells_until = maxf(boost_shells_until, now) + 600.0
			boost_xp_until = maxf(boost_xp_until, now) + 600.0
		_:
			return false
	stats_changed.emit()
	return true


# ----------------------------------- Квесты ----------------------------------

func has_active_quest() -> bool:
	return not quest_data.is_empty()


func quest_is_from(npc_id: String) -> bool:
	return has_active_quest() and quest_npc == npc_id


func quest_can_complete() -> bool:
	if not has_active_quest():
		return false
	return quest_progress >= float(int(quest_data.get("target", 0)))


func quest_target() -> int:
	return int(quest_data.get("target", 0))


func npc_next_quest(npc_id: String) -> Dictionary:
	var chain: Array = GameData.QUEST_CHAINS.get(npc_id, [])
	var idx: int = int(npc_next_index.get(npc_id, 0))
	if idx < chain.size():
		return chain[idx]
	var repeat_idx: int = idx - chain.size()
	return GameData.make_repeat_quest(npc_id, repeat_idx)


func accept_quest(npc_id: String) -> Dictionary:
	if has_active_quest():
		return quest_data
	var chain: Array = GameData.QUEST_CHAINS.get(npc_id, [])
	var idx: int = int(npc_next_index.get(npc_id, 0))
	quest_npc = npc_id
	quest_index = idx
	quest_data = npc_next_quest(npc_id).duplicate()
	quest_progress = 0.0
	if idx >= chain.size():
		quest_repeat = idx - chain.size() + 1
	_quest_sync_static()
	quest_changed.emit()
	return quest_data


func complete_quest() -> Dictionary:
	var q: Dictionary = quest_data.duplicate()
	var rs: int = int(q.get("reward_shells", 0))
	var rp: int = int(q.get("reward_pearls", 0))
	var rxp: int = int(q.get("reward_xp", 0))
	npc_next_index[quest_npc] = quest_index + 1
	quest_npc = ""
	quest_data = {}
	quest_progress = 0.0
	quest_index = 0
	quest_changed.emit()
	if rs > 0:
		add_shells(rs)
	if rp > 0:
		add_pearls(rp)
	if rxp > 0:
		add_xp(rxp)
	quest_completed.emit(q, rs, rp, rxp)
	return q


func _quest_on_collect(ptype: String, amount: int) -> void:
	if not has_active_quest():
		return
	var kind: String = String(quest_data.get("kind", ""))
	if kind == "collect_any":
		quest_progress += float(amount)
	elif kind == "collect_type" and String(quest_data.get("ptype", "")) == ptype:
		quest_progress += float(amount)
	else:
		return
	quest_changed.emit()


func _quest_on_convert(shells_gained: int) -> void:
	if not has_active_quest():
		return
	if String(quest_data.get("kind", "")) == "convert":
		quest_progress += float(shells_gained)
		quest_changed.emit()


func _quest_sync_static() -> void:
	if not has_active_quest():
		return
	var kind: String = String(quest_data.get("kind", ""))
	match kind:
		"tool_tier":
			quest_progress = float(tool_tier)
		"backpack_tier":
			quest_progress = float(backpack_tier)
		"buy_helper":
			quest_progress = float(helper_count)
		"level":
			quest_progress = float(level)
		_:
			return
	quest_changed.emit()


# -------------------------------- Сохранение ---------------------------------

func save_game(player_pos: Variant) -> void:
	var data: Dictionary = {
		"version": 1,
		"shells": shells,
		"pearls": pearls,
		"level": level,
		"xp": xp,
		"plankton": plankton.duplicate(),
		"tool_tier": tool_tier,
		"backpack_tier": backpack_tier,
		"fin_tier": fin_tier,
		"helper_count": helper_count,
		"golden_helper_count": golden_helper_count,
		"total_collected": total_collected,
		"total_converted_shells": total_converted_shells,
		"sound_on": sound_on,
		"helper_bond": helper_bond.duplicate(),
		"boost_shells_until": boost_shells_until,
		"boost_xp_until": boost_xp_until,
		"npc_next_index": npc_next_index.duplicate(),
		"quest_npc": quest_npc,
		"quest_index": quest_index,
		"quest_progress": quest_progress,
		"pos": [player_pos.x, player_pos.y],
	}
	if player_pos is Vector3:
		data["pos3d"] = [player_pos.x, player_pos.y, player_pos.z]
	if has_active_quest():
		data["quest_data"] = quest_data.duplicate()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Coral Swarm: не удалось записать сейв: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()


## Загружает сохранение. Возвращает позицию игрока или null, если сейва нет.
func load_game() -> Variant:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = parsed
	shells = int(d.get("shells", 0))
	pearls = int(d.get("pearls", 0))
	level = maxi(int(d.get("level", 1)), 1)
	xp = int(d.get("xp", 0))
	var pl: Dictionary = d.get("plankton", {})
	_reset_plankton()
	for t: String in GameData.PLANKTON_TYPES:
		plankton[t] = int(pl.get(t, 0))
	tool_tier = clampi(int(d.get("tool_tier", 0)), 0, GameData.TOOLS.size() - 1)
	backpack_tier = clampi(int(d.get("backpack_tier", 0)), 0, GameData.BACKPACKS.size() - 1)
	fin_tier = clampi(int(d.get("fin_tier", 0)), 0, GameData.FINS.size() - 1)
	helper_count = clampi(int(d.get("helper_count", GameData.START_HELPERS)), 1, GameData.MAX_HELPERS)
	golden_helper_count = clampi(int(d.get("golden_helper_count", 0)), 0, GameData.MAX_GOLDEN_HELPERS)
	total_collected = int(d.get("total_collected", 0))
	total_converted_shells = int(d.get("total_converted_shells", 0))
	sound_on = bool(d.get("sound_on", true))
	var hb: Array = d.get("helper_bond", [])
	helper_bond.clear()
	for v in hb:
		helper_bond.append(int(v))
	_ensure_helper_slots()
	boost_shells_until = float(d.get("boost_shells_until", 0.0))
	boost_xp_until = float(d.get("boost_xp_until", 0.0))
	npc_next_index = (d.get("npc_next_index", {}) as Dictionary).duplicate()
	quest_npc = String(d.get("quest_npc", ""))
	quest_index = int(d.get("quest_index", 0))
	quest_progress = float(d.get("quest_progress", 0.0))
	if d.has("quest_data") and quest_npc != "":
		quest_data = (d.get("quest_data") as Dictionary).duplicate()
	var pos3d: Array = d.get("pos3d", [])
	if pos3d.size() == 3:
		return Vector3(float(pos3d[0]), float(pos3d[1]), float(pos3d[2]))
	var pos: Array = d.get("pos", [])
	if pos.size() == 2:
		return Vector2(float(pos[0]), float(pos[1]))
	return null


func reset_all() -> void:
	shells = 0
	pearls = 0
	level = 1
	xp = 0
	_reset_plankton()
	tool_tier = 0
	backpack_tier = 0
	fin_tier = 0
	helper_count = GameData.START_HELPERS
	golden_helper_count = 0
	helper_bond = [0, 0]
	total_collected = 0
	total_converted_shells = 0
	boost_shells_until = 0.0
	boost_xp_until = 0.0
	quest_npc = ""
	quest_index = 0
	quest_progress = 0.0
	quest_data = {}
	npc_next_index.clear()
	stats_changed.emit()
	plankton_changed.emit()
	quest_changed.emit()
