class_name TerrainHeight
extends RefCounted

## Высота подводного рельефа: одна формула для меша земли, игрока,
## цветов, NPC и декора. Дюнки, подъём к стенкам зоны, выровненные
## площадки у ключевых точек и впадина в Глубокой зоне.

const GATE_XS: Array[float] = [220.0, 440.0, 660.0, 880.0]
const SHOP_POSITIONS: Array[Vector3] = [
	Vector3(46, 0, -22),
	Vector3(300, 0, -30),
	Vector3(520, 0, 26),
	Vector3(740, 0, -28),
	Vector3(960, 0, 24),
]
const HIVE_POS: Vector3 = Vector3(14, 0, 6)
const SPAWN_POS: Vector3 = Vector3(34, 0, 4)
const VOLCANOES: Array[Vector3] = [
	Vector3(985, 0, -42),
	Vector3(1045, 0, 34),
	Vector3(925, 0, 52),
]
const _POIS: Array[Vector3] = [
	Vector3(34, 0, 4),
	Vector3(14, 0, 6),
	Vector3(46, 0, -22),
	Vector3(300, 0, -30),
	Vector3(520, 0, 26),
	Vector3(740, 0, -28),
	Vector3(960, 0, 24),
	Vector3(196, 0, 0),
	Vector3(416, 0, -16),
	Vector3(636, 0, 12),
	Vector3(856, 0, -10),
	Vector3(1076, 0, 14),
	Vector3(985, 0, -42),
	Vector3(1045, 0, 34),
	Vector3(925, 0, 52),
]
const _POI_R: float = 17.0


static func _smooth(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func height(x: float, z: float) -> float:
	# Базовые дюны.
	var h: float = 1.15 * sin(x * 0.045) * cos(z * 0.06) \
		+ 0.7 * sin(x * 0.11 + z * 0.07) \
		+ 0.3 * sin(x * 0.31) * sin(z * 0.27) \
		+ 1.3 * sin(x * 0.013 + 1.7) * cos(z * 0.021 + 0.4)
	# Центральный коридор тропы спокойнее.
	var corridor: float = _smooth(7.0, 30.0, absf(z))
	h *= lerpf(0.15, 1.0, corridor)
	# У ворот — ровные площадки.
	for gx: float in GATE_XS:
		var gf: float = _smooth(3.0, 13.0, absf(x - gx))
		h *= lerpf(0.3, 1.0, gf)
	# Ключевые точки выравниваем к нулю.
	for poi: Vector3 in _POIS:
		var d: float = Vector2(x - poi.x, z - poi.z).length()
		if d < _POI_R:
			h *= _smooth(_POI_R * 0.35, _POI_R, d)
	# Глубокая впадина: понижение в 4-й зоне.
	if x > 660.0 and x < 880.0:
		var mask_x: float = _smooth(660.0, 710.0, x) * (1.0 - _smooth(830.0, 880.0, x))
		var trench: float = exp(-pow(z - 35.0, 2.0) / 220.0)
		h -= 3.0 * mask_x * trench
	# Подъём к стенкам мира (дальняя стена выше).
	var edge: float = _smooth(64.0, 104.0, absf(z))
	h += edge * edge * (7.5 if z < 0.0 else 5.0)
	return h
