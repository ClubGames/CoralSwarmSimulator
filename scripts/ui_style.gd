class_name UiStyle
extends RefCounted

## Общие стили интерфейса в морском стиле.


static func panel_style(bg: Color, border: Color = Color(1, 1, 1, 0.25), radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	return s


static func button_style(bg: Color) -> StyleBoxFlat:
	return panel_style(bg, Color(1, 1, 1, 0.35), 10)


static func make_button(text: String, bg: Color = Color(0.1, 0.45, 0.62, 0.95), font_size: int = 17) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_stylebox_override("normal", button_style(bg))
	b.add_theme_stylebox_override("hover", button_style(bg.lightened(0.18)))
	b.add_theme_stylebox_override("pressed", button_style(bg.darkened(0.18)))
	b.add_theme_stylebox_override("disabled", button_style(Color(0.3, 0.35, 0.4, 0.7)))
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(0.75, 0.78, 0.8, 0.8))
	b.add_theme_font_size_override("font_size", font_size)
	return b


static func make_label(text: String, size: int = 16, color: Color = Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("outline_size", 5)
	return l


static func format_time(seconds_left: float) -> String:
	var s: int = int(ceil(seconds_left))
	var m: int = s / 60
	var r: int = s % 60
	return "%d:%02d" % [m, r]
