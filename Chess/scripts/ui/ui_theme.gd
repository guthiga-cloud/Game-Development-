class_name UITheme
extends RefCounted

const BG_DEEP := Color(0.055, 0.067, 0.094, 1.0)
const BG_SURFACE := Color(0.098, 0.118, 0.165, 0.96)
const BG_CARD := Color(0.125, 0.149, 0.208, 0.98)
const BG_CARD_HOVER := Color(0.165, 0.196, 0.270, 1.0)
const ACCENT_GOLD := Color(0.867, 0.678, 0.255, 1.0)
const ACCENT_GOLD_BRIGHT := Color(0.969, 0.824, 0.451, 1.0)
const ACCENT_EMERALD := Color(0.184, 0.678, 0.486, 1.0)
const ACCENT_DANGER := Color(0.835, 0.247, 0.278, 1.0)
const TEXT_PRIMARY := Color(0.953, 0.961, 0.976, 1.0)
const TEXT_MUTED := Color(0.620, 0.663, 0.745, 1.0)
const BORDER_SUBTLE := Color(0.245, 0.285, 0.375, 0.65)


static func create_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16

	# Default Button
	t.set_stylebox("normal", "Button", make_box(BG_CARD, BORDER_SUBTLE, 10, 1, 16, 10))
	t.set_stylebox("hover", "Button", make_box(BG_CARD_HOVER, ACCENT_GOLD, 10, 1, 16, 10))
	t.set_stylebox("pressed", "Button", make_box(Color(0.085, 0.105, 0.15, 1.0), ACCENT_GOLD_BRIGHT, 10, 2, 16, 10))
	t.set_stylebox("focus", "Button", make_box(BG_CARD_HOVER, ACCENT_GOLD, 10, 2, 16, 10))
	t.set_stylebox("disabled", "Button", make_box(Color(0.09, 0.10, 0.13, 0.6), Color(0.18, 0.20, 0.25, 0.4), 10, 1, 16, 10))
	t.set_color("font_color", "Button", TEXT_PRIMARY)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", ACCENT_GOLD_BRIGHT)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.48, 0.55, 0.7))

	# PanelContainer
	t.set_stylebox("panel", "PanelContainer", make_box(BG_SURFACE, BORDER_SUBTLE, 14, 1, 18, 16))

	# LineEdit
	t.set_stylebox("normal", "LineEdit", make_box(Color(0.075, 0.090, 0.129, 1.0), BORDER_SUBTLE, 8, 1, 12, 8))
	t.set_stylebox("focus", "LineEdit", make_box(Color(0.09, 0.11, 0.16, 1.0), ACCENT_GOLD, 8, 2, 12, 8))
	t.set_color("font_color", "LineEdit", TEXT_PRIMARY)

	# OptionButton
	t.set_stylebox("normal", "OptionButton", make_box(BG_CARD, BORDER_SUBTLE, 8, 1, 12, 8))
	t.set_stylebox("hover", "OptionButton", make_box(BG_CARD_HOVER, ACCENT_GOLD, 8, 1, 12, 8))
	t.set_stylebox("pressed", "OptionButton", make_box(BG_CARD, ACCENT_GOLD_BRIGHT, 8, 1, 12, 8))

	# Labels
	t.set_color("font_color", "Label", TEXT_PRIMARY)

	# PopupMenu
	t.set_stylebox("panel", "PopupMenu", make_box(Color(0.09, 0.11, 0.15, 0.99), ACCENT_GOLD, 10, 1, 6, 6))
	t.set_stylebox("hover", "PopupMenu", make_box(BG_CARD_HOVER, Color.TRANSPARENT, 6, 0, 8, 6))
	t.set_color("font_color", "PopupMenu", TEXT_PRIMARY)
	t.set_color("font_hover_color", "PopupMenu", ACCENT_GOLD_BRIGHT)

	return t


static func make_box(
	bg: Color,
	border: Color = Color.TRANSPARENT,
	radius: int = 10,
	border_w: int = 1,
	pad_x: int = 14,
	pad_y: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func style_primary_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_box(Color(0.76, 0.56, 0.16, 1.0), ACCENT_GOLD_BRIGHT, 10, 1, 20, 12))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.86, 0.65, 0.21, 1.0), Color.WHITE, 10, 1, 20, 12))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.62, 0.44, 0.12, 1.0), ACCENT_GOLD_BRIGHT, 10, 2, 20, 12))
	btn.add_theme_color_override("font_color", Color(0.06, 0.06, 0.08, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.04, 0.04, 0.06, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.06, 0.06, 0.08, 1.0))


static func style_emerald_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_box(Color(0.14, 0.52, 0.37, 1.0), ACCENT_EMERALD, 10, 1, 18, 11))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.18, 0.63, 0.45, 1.0), Color(0.55, 0.95, 0.78, 1.0), 10, 1, 18, 11))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.11, 0.42, 0.30, 1.0), ACCENT_EMERALD, 10, 2, 18, 11))
	btn.add_theme_color_override("font_color", Color.WHITE)


static func style_danger_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_box(Color(0.55, 0.16, 0.19, 0.95), ACCENT_DANGER, 10, 1, 16, 10))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.72, 0.20, 0.24, 1.0), Color(1.0, 0.55, 0.58, 1.0), 10, 1, 16, 10))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.45, 0.12, 0.15, 1.0), ACCENT_DANGER, 10, 2, 16, 10))
	btn.add_theme_color_override("font_color", Color.WHITE)
