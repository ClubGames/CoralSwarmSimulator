extends CanvasLayer

## HUD: статистика, баллон планктона, трекер квеста, диалоги NPC,
## виртуальный джойстик, тосты, баннеры зон и повышенного уровня.

signal interact_requested
signal shop_requested
signal save_requested
signal reset_requested
signal toggle_shadows_requested
signal dialog_action

const COL_PANEL: Color = Color(0.03, 0.18, 0.3, 0.82)
const COL_ACCENT: Color = Color(0.1, 0.5, 0.65, 0.95)

var _level_label: Label
var _shells_label: Label
var _pearls_label: Label
var _boost_label: Label
var _xp_bar: ProgressBar
var _backpack_bar: ProgressBar
var _backpack_label: Label
var _plankton_label: Label
var _quest_panel: PanelContainer
var _quest_title: Label
var _quest_text: Label
var _quest_bar: ProgressBar
var _quest_progress_label: Label
var _zone_banner: Label
var _levelup_banner: Label
var _toast_label: Label
var _dialog_panel: PanelContainer
var _dialog_title: Label
var _dialog_text: Label
var _dialog_action_btn: Button
var _interact_btn: Button
var _tool_btn: Button
var _tool_held: bool = false
var _help_panel: PanelContainer
var _reset_btn: Button
var _reset_armed: bool = false
var _sound_btn: Button
var _menu_panel: PanelContainer
var _menu_open: bool = false

var _joy_base: Panel
var _joy_knob: Panel
var _joy_touch_index: int = -1 # -1 нет, -2 мышь, >=0 индекс пальца
var _joy_vector: Vector2 = Vector2.ZERO

var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _levelup_timer: float = 0.0
var _ui_tick: float = 0.0
var _dialog_open: bool = false
var _quest_tracker_visible: bool = true


func _ready() -> void:
	layer = 10
	_build()
	GameState.stats_changed.connect(_refresh_stats)
	GameState.plankton_changed.connect(_refresh_backpack)
	GameState.quest_changed.connect(_refresh_quest)
	GameState.level_up.connect(_on_level_up)
	_refresh_stats()
	_refresh_backpack()
	_refresh_quest()


func is_tool_held() -> bool:
	return _tool_held


func set_tool_active(on: bool) -> void:
	if _tool_btn != null:
		_tool_btn.modulate = Color(1.5, 1.5, 1.5) if on else Color.WHITE
		_tool_btn.text = "Инструмент: ВКЛ" if on else "Инструмент"


func _no_focus(n: Node) -> void:
	for c: Node in n.get_children():
		if c is Button:
			(c as Button).focus_mode = Control.FOCUS_NONE
		_no_focus(c)


func get_joy_vector() -> Vector2:
	return _joy_vector


func is_dialog_open() -> bool:
	return _dialog_open or _menu_open


func toggle_menu() -> void:
	if _menu_open:
		close_menu()
	else:
		_menu_open = true
		if _menu_panel != null:
			_menu_panel.visible = true
		if _sound_btn != null:
			_sound_btn.text = "Звук: вкл" if GameState.sound_on else "Звук: выкл"
		Sound.play_click()


func close_menu() -> void:
	_menu_open = false
	if _menu_panel != null:
		_menu_panel.visible = false
	if _help_panel != null:
		_help_panel.visible = false


func is_menu_open() -> bool:
	return _menu_open


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- Панель статистики слева сверху ---
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(COL_PANEL))
	stats_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	stats_panel.position = Vector2(10, 10)
	stats_panel.size = Vector2(232, 122)
	root.add_child(stats_panel)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 3)
	stats_panel.add_child(stats_box)
	_level_label = UiStyle.make_label("Уровень 1", 19, Color(1.0, 0.9, 0.5))
	stats_box.add_child(_level_label)
	_xp_bar = _make_bar(190, 14, Color(0.55, 0.4, 0.95))
	stats_box.add_child(_xp_bar)
	var cur_box := HBoxContainer.new()
	cur_box.add_theme_constant_override("separation", 14)
	stats_box.add_child(cur_box)
	_shells_label = UiStyle.make_label("Ракушек: 0", 17, Color(1.0, 0.85, 0.55))
	cur_box.add_child(_shells_label)
	_pearls_label = UiStyle.make_label("Жемчуга: 0", 17, Color(0.75, 0.95, 1.0))
	cur_box.add_child(_pearls_label)
	_boost_label = UiStyle.make_label("", 14, Color(1.0, 0.6, 0.4))
	stats_box.add_child(_boost_label)

	# --- Баллон планктона по центру сверху ---
	var bp_panel := PanelContainer.new()
	bp_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(COL_PANEL))
	bp_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bp_panel.position = Vector2(-190, 8)
	bp_panel.custom_minimum_size = Vector2(380, 0)
	bp_panel.size = Vector2(380, 82)
	root.add_child(bp_panel)
	var bp_box := VBoxContainer.new()
	bp_box.add_theme_constant_override("separation", 2)
	bp_panel.add_child(bp_box)
	_backpack_bar = _make_bar(350, 24, Color(0.3, 0.9, 0.55))
	bp_box.add_child(_backpack_bar)
	_backpack_label = UiStyle.make_label("0 / 25", 16, Color.WHITE)
	_backpack_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backpack_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_backpack_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_backpack_bar.add_child(_backpack_label)
	_plankton_label = UiStyle.make_label("", 13, Color(0.85, 0.95, 1.0))
	_plankton_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bp_box.add_child(_plankton_label)

		# --- Меню паузы (Esc / P) вместо кнопок в углу экрана ---
	_menu_panel = PanelContainer.new()
	_menu_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(Color(0.04, 0.15, 0.27, 0.97), Color(1, 0.9, 0.5, 0.65), 16))
	_menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	_menu_panel.position = Vector2(-160, -238)
	_menu_panel.custom_minimum_size = Vector2(320, 476)
	_menu_panel.size = Vector2(320, 476)
	_menu_panel.visible = false
	root.add_child(_menu_panel)
	var m_box := VBoxContainer.new()
	m_box.add_theme_constant_override("separation", 10)
	_menu_panel.add_child(m_box)
	var m_title: Label = UiStyle.make_label("Меню", 24, Color(1.0, 0.9, 0.5))
	m_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_box.add_child(m_title)
	var m_shop: Button = UiStyle.make_button("Магазин (Tab)", Color(0.85, 0.55, 0.12, 0.95), 18)
	m_shop.custom_minimum_size = Vector2(0, 46)
	m_shop.pressed.connect(func() -> void: close_menu(); shop_requested.emit())
	m_box.add_child(m_shop)
	var m_save: Button = UiStyle.make_button("Сохранить", COL_ACCENT, 18)
	m_save.custom_minimum_size = Vector2(0, 46)
	m_save.pressed.connect(func() -> void: save_requested.emit())
	m_box.add_child(m_save)
	var m_quest: Button = UiStyle.make_button("Трекер квеста: показать / скрыть", COL_ACCENT, 17)
	m_quest.custom_minimum_size = Vector2(0, 46)
	m_quest.pressed.connect(_toggle_quest_tracker)
	m_box.add_child(m_quest)
	_sound_btn = UiStyle.make_button("Звук: вкл", COL_ACCENT, 18)
	_sound_btn.custom_minimum_size = Vector2(0, 46)
	_sound_btn.text = "Звук: вкл" if GameState.sound_on else "Звук: выкл"
	_sound_btn.pressed.connect(_toggle_sound)
	m_box.add_child(_sound_btn)
	var m_shadow: Button = UiStyle.make_button("Тени: показать / скрыть", COL_ACCENT, 17)
	m_shadow.custom_minimum_size = Vector2(0, 46)
	m_shadow.pressed.connect(func() -> void: toggle_shadows_requested.emit())
	m_box.add_child(m_shadow)
	var m_help: Button = UiStyle.make_button("Помощь", COL_ACCENT, 18)
	m_help.custom_minimum_size = Vector2(0, 46)
	m_help.pressed.connect(func() -> void: _help_panel.visible = true)
	m_box.add_child(m_help)
	var m_close: Button = UiStyle.make_button("Продолжить", Color(0.12, 0.6, 0.3, 0.95), 18)
	m_close.custom_minimum_size = Vector2(0, 46)
	m_close.pressed.connect(close_menu)
	m_box.add_child(m_close)

# --- Трекер квеста под кнопками ---
	_quest_panel = PanelContainer.new()
	_quest_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(COL_PANEL))
	_quest_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_panel.position = Vector2(-268, 10)
	_quest_panel.custom_minimum_size = Vector2(258, 0)
	_quest_panel.size = Vector2(258, 196)
	root.add_child(_quest_panel)
	var q_box := VBoxContainer.new()
	q_box.add_theme_constant_override("separation", 3)
	_quest_panel.add_child(q_box)
	_quest_title = UiStyle.make_label("Квест", 16, Color(1.0, 0.9, 0.5))
	q_box.add_child(_quest_title)
	_quest_text = UiStyle.make_label("", 14)
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_box.add_child(_quest_text)
	_quest_bar = _make_bar(228, 16, Color(0.95, 0.7, 0.25))
	q_box.add_child(_quest_bar)
	_quest_progress_label = UiStyle.make_label("", 14, Color(0.85, 1.0, 0.9))
	_quest_bar.add_child(_quest_progress_label)
	_quest_progress_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quest_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# --- Баннер зоны (центр) ---
	_zone_banner = _center_banner(34)
	_zone_banner.modulate.a = 0.0
	root.add_child(_zone_banner)
	_levelup_banner = _center_banner(40)
	_levelup_banner.offset_top = -90.0
	_levelup_banner.modulate.a = 0.0
	_levelup_banner.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	root.add_child(_levelup_banner)

	# --- Тост (центр, ниже середины) ---
	_toast_label = _center_banner(19)
	_toast_label.offset_top = 130.0
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	# --- Диалог NPC (низ по центру) ---
	_dialog_panel = PanelContainer.new()
	_dialog_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(Color(0.04, 0.14, 0.24, 0.94), Color(1, 0.9, 0.5, 0.6)))
	_dialog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialog_panel.position = Vector2(-310, -168)
	_dialog_panel.custom_minimum_size = Vector2(620, 140)
	_dialog_panel.size = Vector2(620, 140)
	_dialog_panel.visible = false
	root.add_child(_dialog_panel)
	var d_box := VBoxContainer.new()
	d_box.add_theme_constant_override("separation", 6)
	_dialog_panel.add_child(d_box)
	_dialog_title = UiStyle.make_label("NPC", 19, Color(1.0, 0.9, 0.5))
	d_box.add_child(_dialog_title)
	_dialog_text = UiStyle.make_label("", 16)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.custom_minimum_size = Vector2(590, 52)
	d_box.add_child(_dialog_text)
	var d_btns := HBoxContainer.new()
	d_btns.alignment = BoxContainer.ALIGNMENT_END
	d_btns.add_theme_constant_override("separation", 10)
	d_box.add_child(d_btns)
	_dialog_action_btn = UiStyle.make_button("Взять квест", Color(0.85, 0.55, 0.12, 0.95), 17)
	_dialog_action_btn.pressed.connect(func() -> void: dialog_action.emit())
	d_btns.add_child(_dialog_action_btn)
	var d_close: Button = UiStyle.make_button("Закрыть", COL_ACCENT, 17)
	d_close.pressed.connect(hide_dialog)
	d_btns.add_child(d_close)

	# --- Кнопка взаимодействия (правый низ) ---
	_interact_btn = UiStyle.make_button("E", Color(0.85, 0.55, 0.12, 0.95), 18)
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.position = Vector2(-176, -128)
	_interact_btn.custom_minimum_size = Vector2(156, 58)
	_interact_btn.size = Vector2(156, 58)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func() -> void: interact_requested.emit())
	root.add_child(_interact_btn)

	# --- Кнопка инструмента (удерживать) ---
	_tool_btn = UiStyle.make_button("Инструмент", Color(0.55, 0.3, 0.85, 0.95), 17)
	_tool_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tool_btn.position = Vector2(-176, -202)
	_tool_btn.custom_minimum_size = Vector2(156, 58)
	_tool_btn.size = Vector2(156, 58)
	_tool_btn.button_down.connect(func() -> void: _tool_held = true)
	_tool_btn.button_up.connect(func() -> void: _tool_held = false)
	root.add_child(_tool_btn)

	# --- Виртуальный джойстик (левый низ) ---
	_joy_base = _make_joy_panel(150, Color(1, 1, 1, 0.10))
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.position = Vector2(24, -174)
	_joy_base.size = Vector2(150, 150)
	root.add_child(_joy_base)
	_joy_knob = _make_joy_panel(66, Color(1, 1, 1, 0.35))
	_joy_knob.position = Vector2(42, 42)
	_joy_base.add_child(_joy_knob)

	_no_focus(root)
	_joy_base.visible = false
	_build_help(root)


func _center_banner(font_size: int) -> Label:
	var l: Label = UiStyle.make_label("", font_size, Color.WHITE)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(-400, -24)
	l.size = Vector2(800, 48)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_bar(width: int, height: int, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, height)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.corner_radius_top_left = 8
	bg.corner_radius_top_right = 8
	bg.corner_radius_bottom_left = 8
	bg.corner_radius_bottom_right = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 8
	fill.corner_radius_top_right = 8
	fill.corner_radius_bottom_left = 8
	fill.corner_radius_bottom_right = 8
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _set_bar_fill(bar: ProgressBar, col: Color) -> void:
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	fill.bg_color = col
	bar.add_theme_stylebox_override("fill", fill)


func _make_joy_panel(size_px: int, col: Color) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(size_px, size_px)
	p.size = Vector2(size_px, size_px)
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = Color(1, 1, 1, 0.35)
	s.set_border_width_all(2)
	s.set_corner_radius_all(size_px / 2)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_help(root: Control) -> void:
	_help_panel = PanelContainer.new()
	_help_panel.add_theme_stylebox_override("panel", UiStyle.panel_style(Color(0.04, 0.15, 0.26, 0.97), Color(1, 0.9, 0.5, 0.65)))
	_help_panel.set_anchors_preset(Control.PRESET_CENTER)
	_help_panel.position = Vector2(-330, -240)
	_help_panel.custom_minimum_size = Vector2(660, 0)
	_help_panel.size = Vector2(660, 512)
	_help_panel.visible = false
	root.add_child(_help_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_help_panel.add_child(box)
	var title: Label = UiStyle.make_label("Как играть в Coral Swarm Simulator", 21, Color(1.0, 0.9, 0.5))
	box.add_child(title)
	var text: Label = UiStyle.make_label(
		"Цель: собирай планктон с морских цветов, неси его в Ракушечный улей и превращай в ракушки.\n\n"
		+ "Управление:\n"
		+ "• WASD или стрелки — плыть. Shift — спринт.\n"
		+ "• На телефоне — виртуальный джойстик слева внизу (наклони до упора для спринта).\n"
		+ "• E (или кнопка справа внизу) — поговорить с NPC и открыть магазин у прилавка.\n"
		+ "• Магазин открывается клавишей Tab из любого места мира (стойки магазинов стоят в каждой зоне).\n• Esc — меню паузы: магазин, сохранение, звук, тени, помощь.\n• Зажми Space или ЛКМ — инструмент работает, рыбки собирают вдвое быстрее.\n\n"
		+ "Светящиеся рыбки сами собирают планктон, пока ты рядом с цветком. Чем больше рыбок и мощнее инструмент — тем быстрее сбор.\n"
		+ "Выполняй квесты обитателей океана, открывай новые зоны за воротами и не дай медузам себя замедлить!",
		15)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(620, 0)
	box.add_child(text)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 10)
	box.add_child(btns)
	_reset_btn = UiStyle.make_button("Сбросить сохранение", Color(0.72, 0.2, 0.18, 0.95), 16)
	_reset_btn.pressed.connect(_on_reset_pressed)
	btns.add_child(_reset_btn)
	var close_btn: Button = UiStyle.make_button("Закрыть", COL_ACCENT, 16)
	close_btn.pressed.connect(func() -> void: _help_panel.visible = false)
	btns.add_child(close_btn)


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "Точно сбросить? Нажми ещё раз"
		return
	_reset_armed = false
	_reset_btn.text = "Сбросить сохранение"
	_help_panel.visible = false
	reset_requested.emit()


func _toggle_sound() -> void:
	GameState.sound_on = not GameState.sound_on
	_sound_btn.text = "Звук: вкл" if GameState.sound_on else "Звук: выкл"
	if GameState.sound_on:
		Sound.play_click()


func _toggle_quest_tracker() -> void:
	_quest_tracker_visible = not _quest_tracker_visible
	_refresh_quest()


# ------------------------------ Джойстик -------------------------------------

func _joy_center() -> Vector2:
	var h: float = get_viewport().get_visible_rect().size.y
	return Vector2(99, h - 99)


func _input(event: InputEvent) -> void:
	if _joy_base != null and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		_joy_base.visible = true
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed and _joy_touch_index == -1 and t.position.x < 260.0 and t.position.y > get_viewport().get_visible_rect().size.y - 260.0:
			_joy_touch_index = t.index
			_update_joy(t.position)
		elif not t.pressed and t.index == _joy_touch_index:
			_reset_joy()
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == _joy_touch_index:
			_update_joy(d.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _joy_touch_index == -1 and mb.position.x < 260.0 and mb.position.y > get_viewport().get_visible_rect().size.y - 260.0:
				_joy_touch_index = -2
				_update_joy(mb.position)
			elif not mb.pressed and _joy_touch_index == -2:
				_reset_joy()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _joy_touch_index == -2:
			_update_joy(mm.position)


func _update_joy(screen_pos: Vector2) -> void:
	var center: Vector2 = _joy_center()
	var vec: Vector2 = (screen_pos - center) / 72.0
	if vec.length() > 1.0:
		vec = vec.normalized()
	if vec.length() < 0.12:
		vec = Vector2.ZERO
	_joy_vector = vec
	_joy_knob.position = Vector2(42, 42) + vec * 36.0
	_joy_base.modulate.a = 1.0


func _reset_joy() -> void:
	_joy_touch_index = -1
	_joy_vector = Vector2.ZERO
	_joy_knob.position = Vector2(42, 42)
	_joy_base.modulate.a = 0.55


# ------------------------------ Обновления -----------------------------------

func _refresh_stats() -> void:
	_level_label.text = "Уровень %d" % GameState.level
	_shells_label.text = "Ракушек: %s" % GameData.fmt(GameState.shells)
	_pearls_label.text = "Жемчуга: %d" % GameState.pearls
	if _sound_btn != null:
		_sound_btn.text = "Звук: вкл" if GameState.sound_on else "Звук: выкл"
	var need: int = GameData.xp_to_next(GameState.level)
	_xp_bar.max_value = float(need)
	_xp_bar.value = float(GameState.xp)
	var left: float = GameState.boost_seconds_left()
	if left > 0.0:
		_boost_label.text = "Буст x2 активен: %s" % UiStyle.format_time(left)
	else:
		_boost_label.text = ""


func _refresh_backpack() -> void:
	var total: int = GameState.plankton_total()
	var cap: int = GameState.backpack_capacity()
	_backpack_bar.max_value = float(cap)
	_backpack_bar.value = float(total)
	_backpack_label.text = "Баллон: %d / %d" % [total, cap]
	var frac: float = float(total) / float(maxi(cap, 1))
	if GameState.backpack_full():
		_set_bar_fill(_backpack_bar, Color(0.95, 0.3, 0.25))
	elif frac > 0.8:
		_set_bar_fill(_backpack_bar, Color(0.95, 0.65, 0.25))
	else:
		_set_bar_fill(_backpack_bar, Color(0.3, 0.9, 0.55))
	var parts: Array[String] = []
	for t: String in GameData.PLANKTON_TYPES:
		var n: int = int(GameState.plankton.get(t, 0))
		if n > 0:
			parts.append("%s: %d" % [GameData.PLANKTON_NAMES[t].replace(" планктон", ""), n])
	_plankton_label.text = "  •  ".join(PackedStringArray(parts)) if not parts.is_empty() else "Баллон пуст — подплыви к морским цветам!"


func _refresh_quest() -> void:
	var show_q: bool = _quest_tracker_visible and GameState.has_active_quest()
	_quest_panel.visible = show_q
	if not GameState.has_active_quest():
		return
	var npc_name: String = String(GameData.NPC_INFO.get(GameState.quest_npc, {}).get("name", GameState.quest_npc))
	_quest_title.text = "Квест: %s" % npc_name
	_quest_text.text = String(GameState.quest_data.get("text", ""))
	var target: int = GameState.quest_target()
	_quest_bar.max_value = float(maxi(target, 1))
	_quest_bar.value = minf(GameState.quest_progress, float(target))
	if String(GameState.quest_data.get("kind", "")) == "convert":
		_quest_progress_label.text = "%s / %s" % [GameData.fmt(int(GameState.quest_progress)), GameData.fmt(target)]
	else:
		_quest_progress_label.text = "%d / %d" % [int(GameState.quest_progress), target]
	if GameState.quest_can_complete():
		_quest_title.text = "Квест готов! Вернись к %s" % npc_name
		_set_bar_fill(_quest_bar, Color(0.4, 0.95, 0.45))


func _on_level_up(new_level: int) -> void:
	_refresh_stats()
	_levelup_banner.text = "Новый уровень: %d!" % new_level
	_levelup_timer = 2.6
	Sound.play_levelup()


func show_zone(zone_name: String) -> void:
	_zone_banner.text = zone_name
	_banner_timer = 2.4


func show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_timer = 2.2


func show_dialog(title: String, text: String, action_text: String) -> void:
	_dialog_title.text = title
	_dialog_text.text = text
	_dialog_action_btn.text = action_text
	_dialog_action_btn.visible = action_text != ""
	_dialog_panel.visible = true
	_dialog_open = true


func hide_dialog() -> void:
	_dialog_panel.visible = false
	_dialog_open = false


func set_interact_prompt(text: String) -> void:
	if text == "":
		_interact_btn.visible = false
	else:
		_interact_btn.text = text
		_interact_btn.visible = true


func _process(delta: float) -> void:
	_ui_tick += delta
	if _ui_tick >= 0.5:
		_ui_tick = 0.0
		# Обновляем таймер буста и мигание полного баллона.
		var left: float = GameState.boost_seconds_left()
		if left > 0.0:
			_boost_label.text = "Буст x2 активен: %s" % UiStyle.format_time(left)
		if GameState.backpack_full():
			_backpack_label.text = "БАЛЛОН ПОЛОН! К конвертеру!"
			_backpack_bar.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)
		else:
			_backpack_bar.modulate.a = 1.0
			_refresh_backpack()

	if _banner_timer > 0.0:
		_banner_timer -= delta
		_zone_banner.modulate.a = clampf(_banner_timer / 0.8, 0.0, 1.0)
	else:
		_zone_banner.modulate.a = 0.0

	if _levelup_timer > 0.0:
		_levelup_timer -= delta
		_levelup_banner.modulate.a = clampf(_levelup_timer / 0.8, 0.0, 1.0)
	else:
		_levelup_banner.modulate.a = 0.0

	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast_label.modulate.a = clampf(_toast_timer / 0.6, 0.0, 1.0)
	else:
		_toast_label.modulate.a = 0.0
