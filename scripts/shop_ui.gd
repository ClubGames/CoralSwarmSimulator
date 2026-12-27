extends CanvasLayer

## Магазин: инструменты, баллоны, ласты, рыбки-помощники и бусты за жемчуг.
## Открывается кнопкой в HUD или клавишей/кнопкой у прилавка.

signal closed

var _panel: PanelContainer
var _content: VBoxContainer
var _title_label: Label
var _current_tab: String = "helpers"
var _is_open: bool = false


func _ready() -> void:
	layer = 20
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(Color(0.04, 0.15, 0.27, 0.97), Color(1, 0.9, 0.5, 0.65), 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-390, -270)
	_panel.custom_minimum_size = Vector2(780, 540)
	_panel.size = Vector2(780, 540)
	_panel.visible = false
	add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)

	var header := HBoxContainer.new()
	outer.add_child(header)
	_title_label = UiStyle.make_label("Магазин ракушек и жемчуга", 23, Color(1.0, 0.9, 0.5))
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	var close_btn: Button = UiStyle.make_button("Закрыть ✕", COL_CLOSE_BTN, 17)
	close_btn.pressed.connect(close_shop)
	header.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	outer.add_child(tabs)
	_add_tab(tabs, "helpers", "Рыбки")
	_add_tab(tabs, "tools", "Инструменты")
	_add_tab(tabs, "backpacks", "Баллоны")
	_add_tab(tabs, "fins", "Ласты")
	_add_tab(tabs, "special", "Особое ★")

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(750, 380)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 7)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)

	GameState.stats_changed.connect(_refresh_if_open)
	_no_focus(_panel)


const COL_CLOSE_BTN: Color = Color(0.72, 0.2, 0.18, 0.95)


func _add_tab(parent: Container, tab_id: String, title: String) -> void:
	var b: Button = UiStyle.make_button(title, Color(0.1, 0.45, 0.62, 0.95), 16)
	b.custom_minimum_size = Vector2(132, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		_current_tab = tab_id
		Sound.play_click()
		_refresh())
	parent.add_child(b)


func is_open() -> bool:
	return _is_open


func open_shop() -> void:
	_is_open = true
	_panel.visible = true
	_refresh()
	Sound.play_click()


func close_shop() -> void:
	if not _is_open:
		return
	_is_open = false
	_panel.visible = false
	closed.emit()


func _refresh_if_open() -> void:
	if _is_open:
		_refresh()


func _no_focus(n: Node) -> void:
	for c: Node in n.get_children():
		if c is Button:
			(c as Button).focus_mode = Control.FOCUS_NONE
		_no_focus(c)


func _add_icon(row: HBoxContainer, path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.custom_minimum_size = Vector2(56, 56)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(tr)


func _refresh() -> void:
	_title_label.text = "Ракушек: %s    •    Жемчуга: %d" % [GameData.fmt(GameState.shells), GameState.pearls]
	for child: Node in _content.get_children():
		child.queue_free()
	match _current_tab:
		"backpacks":
			_fill_tier_tab(GameData.BACKPACKS, GameState.backpack_tier, "capacity", "мест", func() -> bool: return GameState.buy_backpack())
		"fins":
			_fill_tier_tab(GameData.FINS, GameState.fin_tier, "mult", "скорость планктона", func() -> bool: return GameState.buy_fins())
		"helpers":
			_fill_helpers()
		"special":
			_fill_special()
		_:
			_fill_tier_tab(GameData.TOOLS, GameState.tool_tier, "power", "мощность сбора", func() -> bool: return GameState.buy_tool())
	_no_focus(_content)


func _make_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var style: StyleBoxFlat = UiStyle.panel_style(Color(0.07, 0.26, 0.4, 0.85), Color(1, 1, 1, 0.18), 10)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(row)
	_content.add_child(panel)
	return row


func _row_texts(row: HBoxContainer, title: String, desc: String, stat_text: String) -> void:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(vbox)
	var t: Label = UiStyle.make_label(title, 18, Color(1.0, 0.95, 0.8))
	vbox.add_child(t)
	var d: Label = UiStyle.make_label(desc, 14, Color(0.85, 0.92, 1.0))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(d)
	var s: Label = UiStyle.make_label(stat_text, 15, Color(0.55, 1.0, 0.75))
	vbox.add_child(s)


func _style_buy_btn(b: Button, enabled: bool, text: String) -> void:
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(168, 46)


func _fill_tier_tab(items: Array, owned_tier: int, stat_key: String, _stat_unit: String, buy_callable: Callable) -> void:
	for i: int in range(items.size()):
		var item: Dictionary = items[i]
		var row: HBoxContainer = _make_row()
		var stat_text: String = ""
		if stat_key == "mult":
			stat_text = "Скорость: x%s" % str(item[stat_key])
		elif stat_key == "capacity":
			stat_text = " Вместимость: %s планктона" % GameData.fmt(int(item[stat_key]))
		else:
			stat_text = "Мощность: %d" % int(item[stat_key])
		var icon_prefix: String = "tool_"
		if stat_key == "capacity":
			icon_prefix = "backpack_"
		elif stat_key == "mult":
			icon_prefix = "fin_"
		_add_icon(row, "res://icons/items/%s%d.png" % [icon_prefix, i])
		_row_texts(row, String(item["name"]), String(item["desc"]), stat_text)
		var btn: Button = UiStyle.make_button("", Color(0.12, 0.6, 0.3, 0.95), 16)
		row.add_child(btn)
		if i < owned_tier:
			_style_buy_btn(btn, false, "Куплено")
		elif i == owned_tier:
			_style_buy_btn(btn, false, "Сейчас у тебя")
		else:
			var price: int = int(item["price"]) if i == owned_tier + 1 else int(item["price"])
			var can: bool = i == owned_tier + 1 and GameState.shells >= price
			_style_buy_btn(btn, can, "Купить\n%s ракушек" % GameData.fmt(price) if i == owned_tier + 1 else "Сначала предыдущее")
			if i == owned_tier + 1:
				btn.pressed.connect(func() -> void:
					if buy_callable.call():
						Sound.play_buy()
					else:
						Sound.play_error()
					_refresh())


func _fill_helpers() -> void:
	# Обычные рыбки.
	var row1: HBoxContainer = _make_row()
	_add_icon(row1, "res://icons/items/helper.png")
	_row_texts(row1, "Светящаяся рыбка  (у тебя: %d из %d)" % [GameState.helper_count, GameData.MAX_HELPERS],
		"Ещё один помощник в улье: собирает планктон, качает связь и становится сильнее с уровнем.",
		"Цена растёт с каждой новой рыбкой")
	var price: int = GameData.helper_price(GameState.helper_count)
	var btn1: Button = UiStyle.make_button("", Color(0.12, 0.6, 0.3, 0.95), 16)
	row1.add_child(btn1)
	if price < 0:
		_style_buy_btn(btn1, false, "Максимум!")
	else:
		_style_buy_btn(btn1, GameState.shells >= price, "Купить\n%s ракушек" % GameData.fmt(price))
		btn1.pressed.connect(func() -> void:
			if GameState.buy_helper():
				Sound.play_buy()
			else:
				Sound.play_error()
			_refresh())

	# Золотые рыбки за жемчуг.
	var row2: HBoxContainer = _make_row()
	_add_icon(row2, "res://icons/items/golden.png")
	_row_texts(row2, "Золотая рыбка  (у тебя: %d из %d)" % [GameState.golden_helper_count, GameData.MAX_GOLDEN_HELPERS],
		"Собирает втрое мощнее обычной и носит маленькую корону.",
		"Оплата жемчугом из квестов")
	var gprice: int = GameData.golden_helper_price(GameState.golden_helper_count)
	var btn2: Button = UiStyle.make_button("", Color(0.85, 0.55, 0.12, 0.95), 16)
	row2.add_child(btn2)
	if gprice < 0:
		_style_buy_btn(btn2, false, "Максимум!")
	else:
		_style_buy_btn(btn2, GameState.pearls >= gprice, "Купить\n%d жемчуга" % gprice)
		btn2.pressed.connect(func() -> void:
			if GameState.buy_golden_helper():
				Sound.play_buy()
			else:
				Sound.play_error()
			_refresh())

	# Состав улья: уровень связи каждой рыбки.
	var total_h: int = GameState.helper_count + GameState.golden_helper_count
	if total_h > 0:
		var roster: Array[String] = []
		for hi: int in range(total_h):
			if hi >= GameState.helper_count:
				roster.append("Золотая ур.%d" % GameState.helper_level(hi))
			else:
				roster.append("Рыбка ур.%d" % GameState.helper_level(hi))
		var roster_label: Label = UiStyle.make_label("Ракушечный улей: " + "  •  ".join(roster), 14, Color(1.0, 0.9, 0.6))
		roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(roster_label)
	var hint: Label = UiStyle.make_label("Совет: рыбки качают связь — уровень растёт, сила ударов тоже. Зажимай Space или экранную кнопку «Инструмент» — стая собирает вдвое быстрее! Больше двух рыбок на один цветок не набегает.", 14, Color(0.8, 0.9, 1.0))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(hint)


func _fill_special() -> void:
	var items: Array[Dictionary] = [
		{"kind": "shells", "name": "Золотая ракушка", "desc": "x2 ракушек за конвертацию планктона на 10 минут.", "price": 8},
		{"kind": "xp", "name": "Жемчужный опыт", "desc": "x2 опыта на 10 минут. Быстрый путь к новым зонам!", "price": 8},
		{"kind": "all", "name": "Благословение Посейдона", "desc": "x2 ракушек И x2 опыта сразу на 10 минут.", "price": 15},
	]
	for item: Dictionary in items:
		var row: HBoxContainer = _make_row()
		var bkind: String = String(item["kind"])
		if bkind == "all":
			bkind = "both"
		_add_icon(row, "res://icons/items/boost_%s.png" % bkind)
		_row_texts(row, String(item["name"]), String(item["desc"]), "Цена: %d жемчуга" % int(item["price"]))
		var btn: Button = UiStyle.make_button("", Color(0.85, 0.55, 0.12, 0.95), 16)
		row.add_child(btn)
		var kind: String = String(item["kind"])
		var price: int = int(item["price"])
		_style_buy_btn(btn, GameState.pearls >= price, "Купить\n%d жемчуга" % price)
		btn.pressed.connect(func() -> void:
			if GameState.buy_boost(kind):
				Sound.play_buy()
			else:
				Sound.play_error()
			_refresh())
	var hint: Label = UiStyle.make_label("Жемчуг дают за квесты и за каждый новый уровень. Потрать его мудро!", 14, Color(0.8, 0.9, 1.0))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(hint)
