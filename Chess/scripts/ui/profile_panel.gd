extends Control

signal closed

const AVATARS := ["♔", "♕", "♖", "♗", "♘", "♙"]

var _name_edit: LineEdit
var _avatar_buttons: Array[Button] = []


func _ready() -> void:
	theme = UITheme.create_theme()
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 480)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 16, 1, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var header := HBoxContainer.new()
	vb.add_child(header)
	var title := Label.new()
	title.text = "PLAYER PROFILE"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(_on_close)
	header.add_child(close_btn)

	# Name & Avatar
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	vb.add_child(name_row)

	var name_lbl := Label.new()
	name_lbl.text = "Display Name:"
	name_row.add_child(name_lbl)

	_name_edit = LineEdit.new()
	_name_edit.text = str(SaveManager.profile.get("player_name", "Grandmaster"))
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.max_length = 24
	name_row.add_child(_name_edit)

	var av_lbl := Label.new()
	av_lbl.text = "Select Emblem:"
	av_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	vb.add_child(av_lbl)

	var av_row := HBoxContainer.new()
	av_row.add_theme_constant_override("separation", 10)
	vb.add_child(av_row)

	var cur_av := int(SaveManager.profile.get("avatar_id", 0))
	for i in range(AVATARS.size()):
		var b := Button.new()
		b.text = AVATARS[i]
		b.custom_minimum_size = Vector2(56, 52)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			SaveManager.update_avatar(i)
			_highlight_avatar(i)
		)
		av_row.add_child(b)
		_avatar_buttons.append(b)
	_highlight_avatar(cur_av)

	# Stats Grid
	var stats_grid := GridContainer.new()
	stats_grid.columns = 3
	stats_grid.add_theme_constant_override("h_separation", 12)
	stats_grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(stats_grid)

	var p := SaveManager.profile
	var played := int(p.get("games_played", 0))
	var wins := int(p.get("wins", 0))
	var losses := int(p.get("losses", 0))
	var draws := int(p.get("draws", 0))
	var win_rate := (float(wins) / float(maxi(played, 1))) * 100.0

	stats_grid.add_child(_make_stat_card("ELO Rating", str(int(p.get("rating", 1200))), UITheme.ACCENT_GOLD_BRIGHT))
	stats_grid.add_child(_make_stat_card("Games Played", str(played), UITheme.TEXT_PRIMARY))
	stats_grid.add_child(_make_stat_card("Win Rate", "%.0f%%" % win_rate, UITheme.ACCENT_EMERALD))
	stats_grid.add_child(_make_stat_card("Wins", str(wins), UITheme.ACCENT_EMERALD))
	stats_grid.add_child(_make_stat_card("Draws", str(draws), UITheme.TEXT_MUTED))
	stats_grid.add_child(_make_stat_card("Losses", str(losses), UITheme.ACCENT_DANGER))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(footer)

	var save_btn := Button.new()
	save_btn.text = "Save Profile"
	UITheme.style_primary_button(save_btn)
	save_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		SaveManager.update_profile_name(_name_edit.text)
		_on_close()
	)
	footer.add_child(save_btn)


func _highlight_avatar(selected_idx: int) -> void:
	for i in range(_avatar_buttons.size()):
		var b := _avatar_buttons[i]
		if i == selected_idx:
			b.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.24, 0.20, 0.10, 1.0), UITheme.ACCENT_GOLD_BRIGHT, 10, 2, 8, 6))
		else:
			b.remove_theme_stylebox_override("normal")


func _make_stat_card(label_text: String, value_text: String, accent: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 10, 1, 14, 12))
	var vb := VBoxContainer.new()
	card.add_child(vb)
	var v := Label.new()
	v.text = value_text
	v.add_theme_font_size_override("font_size", 24)
	v.add_theme_color_override("font_color", accent)
	vb.add_child(v)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	vb.add_child(l)
	return card


func _on_close() -> void:
	AudioManager.play_sfx("click")
	closed.emit()
	queue_free()
