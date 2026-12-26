class_name GameData
extends RefCounted

## Статические данные баланса: типы планктона, зоны, инструменты, баллоны,
## ласты, цепочки квестов. Никакого состояния — только константы и формулы.

const PLANKTON_TYPES = ["sunny", "kelp", "coral", "shadow", "magma"]
const PLANKTON_NAMES: Dictionary = {
	"sunny": "Солнечный планктон",
	"kelp": "Келповый планктон",
	"coral": "Коралловый планктон",
	"shadow": "Теневой планктон",
	"magma": "Магмовый планктон",
}
const PLANKTON_VALUES = [1, 3, 8, 20, 50]
const PLANKTON_COLORS = [
	Color(1.0, 0.85, 0.35),
	Color(0.35, 0.95, 0.45),
	Color(1.0, 0.45, 0.75),
	Color(0.45, 0.65, 1.0),
	Color(1.0, 0.5, 0.2),
]

const ZONE_W: float = 2400.0
const WORLD_TOP: float = 0.0
const WORLD_BOTTOM: float = 1500.0
const ZONE_COUNT: int = 5

const ZONES = [
	{
		"name": "Мелководный риф",
		"req_level": 1,
		"type": "sunny",
		"tint": Color(0.84, 0.78, 0.54),
		"flower_hp": 6,
		"flower_yield": 4,
		"respawn": 3.5,
		"decor": "reef",
	},
	{
		"name": "Лес келпа",
		"req_level": 3,
		"type": "kelp",
		"tint": Color(0.52, 0.62, 0.38),
		"flower_hp": 12,
		"flower_yield": 6,
		"respawn": 4.0,
		"decor": "kelp",
	},
	{
		"name": "Коралловые сады",
		"req_level": 6,
		"type": "coral",
		"tint": Color(0.8, 0.6, 0.55),
		"flower_hp": 20,
		"flower_yield": 8,
		"respawn": 4.5,
		"decor": "coral",
	},
	{
		"name": "Глубокая впадина",
		"req_level": 10,
		"type": "shadow",
		"tint": Color(0.3, 0.37, 0.48),
		"flower_hp": 32,
		"flower_yield": 11,
		"respawn": 5.0,
		"decor": "deep",
	},
	{
		"name": "Вулканические гейзеры",
		"req_level": 15,
		"type": "magma",
		"tint": Color(0.46, 0.37, 0.33),
		"flower_hp": 50,
		"flower_yield": 15,
		"respawn": 6.0,
		"decor": "vent",
	},
]

const TOOLS = [
	{"name": "Сачок новичка", "price": 0, "power": 1, "desc": "Обычный сачок. С него начинают все собиратели."},
	{"name": "Ковшик из кокоса", "price": 150, "power": 2, "desc": "Прочный ковшик, собирает вдвое быстрее."},
	{"name": "Половник-ракушка", "price": 900, "power": 4, "desc": "Загребает планктон горстями."},
	{"name": "Коралловый пылесос", "price": 4500, "power": 7, "desc": "Втягивает планктон целыми потоками!"},
	{"name": "Жемчужный комбайн", "price": 18000, "power": 12, "desc": "Блестит перламутром и работает как часы."},
	{"name": "Гидро-пушка", "price": 75000, "power": 20, "desc": "Сносит анемоны мощной струёй воды."},
	{"name": "Трезубец Нептуна", "price": 300000, "power": 32, "desc": "Легендарное оружие морского владыки."},
	{"name": "Посох Посейдона", "price": 1200000, "power": 50, "desc": "Вершина мастерства собирателя глубин."},
]

const BACKPACKS = [
	{"name": "Детский рюкзачок", "price": 0, "capacity": 25, "desc": "Мало места, но для начала хватит."},
	{"name": "Баллон «Мини»", "price": 200, "capacity": 60, "desc": "Вдвое больше планктона за один заход."},
	{"name": "Баллон «Турист»", "price": 1200, "capacity": 150, "desc": "Компактный и надёжный."},
	{"name": "Герметичный бак", "price": 6000, "capacity": 400, "desc": "Держит планктон свежим неделями."},
	{"name": "Баллон «Искатель»", "price": 25000, "capacity": 1000, "desc": "Для долгих экспедиций в келп."},
	{"name": "Танк «Баттерфляй»", "price": 100000, "capacity": 2500, "desc": "Резервуар на тысячи светящихся пылинок."},
	{"name": "Саркофаг планктона", "price": 400000, "capacity": 7000, "desc": "Огромный бронированный контейнер."},
	{"name": "Хранилище Посейдона", "price": 1500000, "capacity": 20000, "desc": "В нём поместится целая поляна."},
]

const FINS = [
	{"name": "Обычные ласты", "price": 0, "mult": 1.0, "desc": "Шлёпай по-пластунски."},
	{"name": "Ласты «Спринтер»", "price": 300, "mult": 1.1, "desc": "Чуть быстрее, чем раньше."},
	{"name": "Ласты «Дельфин»", "price": 1500, "mult": 1.22, "desc": "Плывёшь как настоящий дельфин."},
	{"name": "Турбо-ласты", "price": 7000, "mult": 1.35, "desc": "Оставляют за собой пузырьковую волну."},
	{"name": "Ласты «Торпеда»", "price": 30000, "mult": 1.5, "desc": "Скорость заметно чувствуется."},
	{"name": "Крылья ската", "price": 120000, "mult": 1.68, "desc": "Плавные и совершенно бесшумные."},
	{"name": "Ласты Посейдона", "price": 500000, "mult": 1.9, "desc": "Ты быстрее любой рыбы в океане."},
]

const MAX_HELPERS: int = 15
const MAX_GOLDEN_HELPERS: int = 5
const START_HELPERS: int = 2

## Цепочки квестов NPC. kind: collect_any / collect_type / convert /
## tool_tier / backpack_tier / buy_helper / level.
const QUEST_CHAINS: Dictionary = {
	"turtle": [
		{"kind": "collect_any", "target": 15, "text": "Собери 15 планктона с морских цветов. Подплыви к цветам — рыбки сами всё соберут!", "reward_shells": 100, "reward_pearls": 1, "reward_xp": 30},
		{"kind": "convert", "target": 150, "text": "Отнеси планктон в Жемчужный конвертер у причала и преврати его в ракушки.", "reward_shells": 300, "reward_pearls": 2, "reward_xp": 50},
		{"kind": "tool_tier", "target": 1, "text": "Купи в магазине инструмент «Ковшик из кокоса» (кнопка магазина справа вверху).", "reward_shells": 500, "reward_pearls": 2, "reward_xp": 80},
		{"kind": "collect_any", "target": 80, "text": "Собери 80 планктона. Заполняй баллон под завязку и неси к конвертеру!", "reward_shells": 1500, "reward_pearls": 5, "reward_xp": 150},
		{"kind": "buy_helper", "target": 3, "text": "Купи в магазине ещё одну светящуюся рыбку-помощницу. Чем больше стая — тем быстрее сбор!", "reward_shells": 3000, "reward_pearls": 5, "reward_xp": 250},
		{"kind": "convert", "target": 8000, "text": "Преврати 8 000 ракушек в конвертере. Открой мне проход в Лес келпа уровнем 3!", "reward_shells": 12000, "reward_pearls": 10, "reward_xp": 500},
	],
	"octopus": [
		{"kind": "collect_type", "ptype": "kelp", "target": 40, "text": "Собери 40 КЕЛПОВОГО планктона с зелёных водорослей в Лесу келпа.", "reward_shells": 4000, "reward_pearls": 6, "reward_xp": 400},
		{"kind": "collect_any", "target": 250, "text": "Собери 250 любого планктона. Мои щупальца уже чешутся посчитать!", "reward_shells": 9000, "reward_pearls": 8, "reward_xp": 600},
		{"kind": "tool_tier", "target": 3, "text": "Купи «Коралловый пылесос» в магазине. Без него в Коралловых садах делать нечего.", "reward_shells": 15000, "reward_pearls": 10, "reward_xp": 800},
		{"kind": "convert", "target": 60000, "text": "Преврати 60 000 ракушек через Жемчужный конвертер.", "reward_shells": 80000, "reward_pearls": 15, "reward_xp": 1200},
		{"kind": "backpack_tier", "target": 3, "text": "Купи «Герметичный бак» — баллон, в который влезает 400 планктона.", "reward_shells": 100000, "reward_pearls": 15, "reward_xp": 1500},
	],
	"crab": [
		{"kind": "collect_type", "ptype": "coral", "target": 100, "text": "Собери 100 КОРАЛЛОВОГО планктона с розовых кораллов в садах.", "reward_shells": 50000, "reward_pearls": 15, "reward_xp": 1800},
		{"kind": "tool_tier", "target": 4, "text": "Купи «Жемчужный комбайн». Он стоит перламутровых денег, но того стоит!", "reward_shells": 120000, "reward_pearls": 20, "reward_xp": 2200},
		{"kind": "buy_helper", "target": 6, "text": "Собери стаю из 6 светящихся рыбок. Клешни уже аплодируют!", "reward_shells": 200000, "reward_pearls": 25, "reward_xp": 3000},
		{"kind": "convert", "target": 400000, "text": "Преврати 400 000 ракушек. Глубокая впадина откроется на уровне 10.", "reward_shells": 500000, "reward_pearls": 30, "reward_xp": 4000},
	],
	"angler": [
		{"kind": "collect_type", "ptype": "shadow", "target": 150, "text": "Собери 150 ТЕНЕВОГО планктона. Не бойся темноты — мой фонарик светит!", "reward_shells": 400000, "reward_pearls": 30, "reward_xp": 5000},
		{"kind": "backpack_tier", "target": 5, "text": "Купи баллон «Искатель» на 1 000 планктона для глубоководных экспедиций.", "reward_shells": 600000, "reward_pearls": 35, "reward_xp": 6000},
		{"kind": "convert", "target": 2000000, "text": "Преврати 2 000 000 ракушек. Вулканы ждут героев уровня 15!", "reward_shells": 2500000, "reward_pearls": 50, "reward_xp": 8000},
	],
	"shrimp": [
		{"kind": "collect_type", "ptype": "magma", "target": 200, "text": "Собери 200 МАГМОВОГО планктона у гейзеров. Горячо, да? Зато прибыльно!", "reward_shells": 3000000, "reward_pearls": 60, "reward_xp": 10000},
		{"kind": "tool_tier", "target": 6, "text": "Купи «Трезубец Нептуна». Для настоящего вулканолога!", "reward_shells": 5000000, "reward_pearls": 80, "reward_xp": 15000},
		{"kind": "convert", "target": 10000000, "text": "Преврати 10 000 000 ракушек и стань легендой океана!", "reward_shells": 15000000, "reward_pearls": 150, "reward_xp": 30000},
	],
}

const NPC_INFO: Dictionary = {
	"turtle": {"name": "Черепаха Тортила", "zone": 0, "color": Color(0.35, 0.75, 0.4)},
	"octopus": {"name": "Осьминог Окта", "zone": 1, "color": Color(0.65, 0.4, 0.9)},
	"crab": {"name": "Краб Кратос", "zone": 2, "color": Color(0.95, 0.4, 0.3)},
	"angler": {"name": "Рыба Люм", "zone": 3, "color": Color(0.3, 0.4, 0.7)},
	"shrimp": {"name": "Креветка Вулка", "zone": 4, "color": Color(1.0, 0.55, 0.35)},
}


static func fmt(n: int) -> String:
	var neg: bool = n < 0
	var v: int = absi(n)
	var s: String
	if v < 1000:
		s = str(v)
	elif v < 1000000:
		s = "%.1f тыс." % (float(v) / 1000.0)
		if s.ends_with(".0 тыс."):
			s = s.replace(".0 тыс.", " тыс.")
	elif v < 1000000000:
		s = "%.2f млн" % (float(v) / 1000000.0)
		if s.ends_with(".00 млн"):
			s = s.replace(".00 млн", " млн")
	else:
		s = "%.2f млрд" % (float(v) / 1000000000.0)
	return ("-" + s) if neg else s


static func xp_to_next(level: int) -> int:
	return int(80.0 * pow(float(maxi(level, 1)), 1.55)) + 40


static func zone_at_x(x: float) -> int:
	var z: int = int(clampf(floor(x / ZONE_W), 0.0, float(ZONE_COUNT - 1)))
	return z


static func plankton_index(ptype: String) -> int:
	return PLANKTON_TYPES.find(ptype)


static func helper_price(current_count: int) -> int:
	if current_count >= MAX_HELPERS:
		return -1
	var bought: int = maxi(current_count - START_HELPERS, 0)
	return int(250.0 * pow(1.6, float(bought)))


static func golden_helper_price(current_golden: int) -> int:
	if current_golden >= MAX_GOLDEN_HELPERS:
		return -1
	return 20 + current_golden * 15


static func make_repeat_quest(npc_id: String, repeat_index: int) -> Dictionary:
	var info: Dictionary = NPC_INFO.get(npc_id, NPC_INFO["turtle"])
	var zone: int = int(info["zone"])
	var mult: float = pow(2.2, float(repeat_index + 1))
	var kinds: Array[String] = ["collect_type", "collect_any", "convert"]
	var kind: String = kinds[repeat_index % kinds.size()]
	var q: Dictionary = {"kind": kind}
	var base_collect: int = int((60 + zone * 60) * mult)
	var base_convert: int = int((20000 + zone * 40000) * mult)
	if kind == "collect_type":
		q["ptype"] = PLANKTON_TYPES[zone]
		q["target"] = base_collect
		q["text"] = "Ещё! Собери %d планктона типа «%s» в моей зоне." % [base_collect, PLANKTON_NAMES[PLANKTON_TYPES[zone]]]
	elif kind == "collect_any":
		q["target"] = base_collect * 2
		q["text"] = "Собери ещё %d планктона любого типа. Повторение — мать учения!" % (base_collect * 2)
	else:
		q["target"] = base_convert
		q["text"] = "Преврати ещё %s ракушек в Жемчужном конвертере." % fmt(base_convert)
	q["reward_shells"] = int(base_convert * 0.7) + 500
	q["reward_pearls"] = 8 + repeat_index * 4 + zone * 3
	q["reward_xp"] = int(400 * mult) + zone * 300
	q["repeat"] = true
	return q
