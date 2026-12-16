extends Control

signal closed

var _view_mode_opt: OptionButton
var _theme_opt: OptionButton
var _piece_style_opt: OptionButton
var _orientation_opt: OptionButton
var _sfx_check: CheckButton
var _sfx_slider: HSlider
var _music_check: CheckButton
var _music_slider: HSlider
var _anim_check: CheckButton
var _anim_speed_slider: HSlider
var _cam_sens_slider: HSlider
var _auto_rotate_check: CheckButton
var _legal_moves_check: CheckButton
var _coords_check: CheckButton


func _ready() -> void:
	theme = UITheme.create_theme()
	_build_ui()
	_sync_from_settings()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 560)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 16, 1, 26, 22))
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	panel.add_child(root_vb)

	# Header
	var header := HBoxContainer.new()
	root_vb.add_child(header)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(_on_close_pressed)
	header.add_child(close_btn)

	var sep := HSeparator.new()
	root_vb.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	# 1. View mode
	_view_mode_opt = OptionButton.new()
	_view_mode_opt.add_item("2D Classic Board", 0)
	_view_mode_opt.add_item("3D Interactive Board", 1)
	_view_mode_opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("view_mode", "2D" if idx == 0 else "3D")
	)
	list.add_child(_make_row("Board View Mode", _view_mode_opt))

	# 2. Board Theme
	_theme_opt = OptionButton.new()
	var theme_ids := BoardThemes.get_theme_ids()
	for i in range(theme_ids.size()):
		var tid := theme_ids[i]
		_theme_opt.add_item(str(BoardThemes.get_theme(tid)["name"]), i)
		_theme_opt.set_item_metadata(i, tid)
	_theme_opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("board_theme", str(_theme_opt.get_item_metadata(idx)))
	)
	list.add_child(_make_row("Board Theme", _theme_opt))

	# 3. Piece Style
	_piece_style_opt = OptionButton.new()
	var style_ids := BoardThemes.get_piece_style_ids()
	for i in range(style_ids.size()):
		var sid := style_ids[i]
		_piece_style_opt.add_item(str(BoardThemes.PIECE_STYLES[sid]), i)
		_piece_style_opt.set_item_metadata(i, sid)
	_piece_style_opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("piece_style", str(_piece_style_opt.get_item_metadata(idx)))
	)
	list.add_child(_make_row("Chess Piece Style", _piece_style_opt))

	# 4. Board Orientation
	_orientation_opt = OptionButton.new()
	_orientation_opt.add_item("Auto (Player at Bottom)", 0)
	_orientation_opt.add_item("Always White at Bottom", 1)
	_orientation_opt.add_item("Always Black at Bottom", 2)
	_orientation_opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("click")
		var vals := ["auto", "white", "black"]
		SettingsManager.set_setting("board_orientation", vals[idx])
	)
	list.add_child(_make_row("Board Orientation", _orientation_opt))

	# 5. Sound Effects
	_sfx_check = CheckButton.new()
	_sfx_check.toggled.connect(func(on: bool) -> void:
		SettingsManager.set_setting("sfx_enabled", on)
		if on: AudioManager.play_sfx("click")
	)
	list.add_child(_make_row("Sound Effects", _sfx_check))

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.custom_minimum_size = Vector2(220, 24)
	_sfx_slider.value_changed.connect(func(val: float) -> void:
		SettingsManager.set_setting("sfx_volume", val)
	)
	list.add_child(_make_row("SFX Volume", _sfx_slider))

	# 6. Music
	_music_check = CheckButton.new()
	_music_check.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("music_enabled", on)
	)
	list.add_child(_make_row("Ambient Music", _music_check))

	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.custom_minimum_size = Vector2(220, 24)
	_music_slider.value_changed.connect(func(val: float) -> void:
		SettingsManager.set_setting("music_volume", val)
	)
	list.add_child(_make_row("Music Volume", _music_slider))

	# 7. Animations
	_anim_check = CheckButton.new()
	_anim_check.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("animations_enabled", on)
	)
	list.add_child(_make_row("Smooth Animations", _anim_check))

	_anim_speed_slider = HSlider.new()
	_anim_speed_slider.min_value = 0.5
	_anim_speed_slider.max_value = 2.0
	_anim_speed_slider.step = 0.1
	_anim_speed_slider.custom_minimum_size = Vector2(220, 24)
	_anim_speed_slider.value_changed.connect(func(val: float) -> void:
		SettingsManager.set_setting("animation_speed", val)
	)
	list.add_child(_make_row("Animation Speed", _anim_speed_slider))

	# 8. Camera Sensitivity (3D)
	_cam_sens_slider = HSlider.new()
	_cam_sens_slider.min_value = 0.4
	_cam_sens_slider.max_value = 2.0
	_cam_sens_slider.step = 0.1
	_cam_sens_slider.custom_minimum_size = Vector2(220, 24)
	_cam_sens_slider.value_changed.connect(func(val: float) -> void:
		SettingsManager.set_setting("camera_sensitivity", val)
	)
	list.add_child(_make_row("3D Camera Sensitivity", _cam_sens_slider))

	# Gameplay aids
	_auto_rotate_check = CheckButton.new()
	_auto_rotate_check.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("auto_rotate_2p", on)
	)
	list.add_child(_make_row("Auto-Rotate Board (Local 2P)", _auto_rotate_check))

	_legal_moves_check = CheckButton.new()
	_legal_moves_check.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("show_legal_moves", on)
	)
	list.add_child(_make_row("Highlight Legal Moves", _legal_moves_check))

	_coords_check = CheckButton.new()
	_coords_check.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx("click")
		SettingsManager.set_setting("show_coordinates", on)
	)
	list.add_child(_make_row("Show Board Coordinates", _coords_check))

	# Footer
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	root_vb.add_child(footer)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		SettingsManager.reset_defaults()
		_sync_from_settings()
	)
	footer.add_child(reset_btn)

	var done_btn := Button.new()
	done_btn.text = "Save & Close"
	UITheme.style_primary_button(done_btn)
	done_btn.pressed.connect(_on_close_pressed)
	footer.add_child(done_btn)


func _make_row(label_text: String, ctrl: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 38)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	row.add_child(ctrl)
	return row


func _sync_from_settings() -> void:
	_view_mode_opt.selected = 0 if SettingsManager.view_mode == "2D" else 1
	for i in range(_theme_opt.item_count):
		if str(_theme_opt.get_item_metadata(i)) == SettingsManager.board_theme:
			_theme_opt.selected = i
			break
	for i in range(_piece_style_opt.item_count):
		if str(_piece_style_opt.get_item_metadata(i)) == SettingsManager.piece_style:
			_piece_style_opt.selected = i
			break
	var ori_map := {"auto": 0, "white": 1, "black": 2}
	_orientation_opt.selected = int(ori_map.get(SettingsManager.board_orientation, 0))
	_sfx_check.set_pressed_no_signal(SettingsManager.sfx_enabled)
	_sfx_slider.set_value_no_signal(SettingsManager.sfx_volume)
	_music_check.set_pressed_no_signal(SettingsManager.music_enabled)
	_music_slider.set_value_no_signal(SettingsManager.music_volume)
	_anim_check.set_pressed_no_signal(SettingsManager.animations_enabled)
	_anim_speed_slider.set_value_no_signal(SettingsManager.animation_speed)
	_cam_sens_slider.set_value_no_signal(SettingsManager.camera_sensitivity)
	_auto_rotate_check.set_pressed_no_signal(SettingsManager.auto_rotate_2p)
	_legal_moves_check.set_pressed_no_signal(SettingsManager.show_legal_moves)
	_coords_check.set_pressed_no_signal(SettingsManager.show_coordinates)


func _on_close_pressed() -> void:
	AudioManager.play_sfx("click")
	SettingsManager.save_settings()
	closed.emit()
	queue_free()
