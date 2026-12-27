class_name DebtCrushHud
extends Control

signal prev_level_requested
signal next_level_requested
signal restart_requested
signal hint_requested
signal mute_toggled
signal music_toggled
signal sign_in_requested

var _lbl_level: Label
var _lbl_subtitle: Label
var _lbl_debt_remaining: Label
var _lbl_paid_total: Label
var _lbl_moves: Label
var _lbl_combo: Label
var _lbl_stars: Label
var _lbl_save_status: Label
var _btn_sign_in: Button
var _progress_bar: ProgressBar
var _btn_mute: Button
var _btn_music: Button
var _overlay_panel: PanelContainer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_stars: Label
var _overlay_primary_btn: Button


func setup(tex_snowball: Texture2D, tex_bomb: Texture2D, tex_avalanche: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel(tex_snowball, tex_bomb, tex_avalanche)
	_build_overlay()


func _build_panel(
	tex_snowball: Texture2D,
	tex_bomb: Texture2D,
	tex_avalanche: Texture2D,
) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24.0, 16.0)
	panel.size = Vector2(332.0, 608.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.16, 0.28, 0.96)
	style.border_color = Color(0.32, 0.42, 0.68, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "DEBT CRUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.30))
	vbox.add_child(title)

	var level_row := HBoxContainer.new()
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.add_theme_constant_override("separation", 8)
	vbox.add_child(level_row)

	var btn_prev := _make_button("<", Vector2(34, 30))
	btn_prev.pressed.connect(func() -> void: prev_level_requested.emit())
	level_row.add_child(btn_prev)

	_lbl_level = Label.new()
	_lbl_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_level.add_theme_font_size_override("font_size", 15)
	_lbl_level.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	level_row.add_child(_lbl_level)

	var btn_next := _make_button(">", Vector2(34, 30))
	btn_next.pressed.connect(func() -> void: next_level_requested.emit())
	level_row.add_child(btn_next)

	_lbl_subtitle = Label.new()
	_lbl_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_subtitle.add_theme_font_size_override("font_size", 12)
	_lbl_subtitle.add_theme_color_override("font_color", Color(0.68, 0.76, 0.92))
	vbox.add_child(_lbl_subtitle)

	_build_debt_card(vbox)
	_build_stats_row(vbox)

	_lbl_combo = Label.new()
	_lbl_combo.text = "Match 3+ to crush debt!"
	_lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_combo.add_theme_font_size_override("font_size", 14)
	_lbl_combo.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	vbox.add_child(_lbl_combo)

	_build_guide_card(vbox, tex_snowball, tex_bomb, tex_avalanche)
	_build_action_buttons(vbox)
	_build_save_row(vbox)


func _build_debt_card(parent: VBoxContainer) -> void:
	var debt_card := _make_card(Color(0.10, 0.13, 0.23))
	parent.add_child(debt_card)
	var debt_box := VBoxContainer.new()
	debt_box.add_theme_constant_override("separation", 4)
	debt_card.add_child(debt_box)

	var debt_hdr := Label.new()
	debt_hdr.text = "DEBT REMAINING"
	debt_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	debt_hdr.add_theme_font_size_override("font_size", 11)
	debt_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	debt_box.add_child(debt_hdr)

	_lbl_debt_remaining = Label.new()
	_lbl_debt_remaining.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_debt_remaining.add_theme_font_size_override("font_size", 32)
	_lbl_debt_remaining.add_theme_color_override("font_color", Color(0.32, 0.95, 0.58))
	debt_box.add_child(_lbl_debt_remaining)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 18)
	_progress_bar.show_percentage = false
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.18, 0.22, 0.36)
	pb_bg.set_corner_radius_all(8)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.20, 0.85, 0.52)
	pb_fill.set_corner_radius_all(8)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	debt_box.add_child(_progress_bar)

	_lbl_stars = Label.new()
	_lbl_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stars.add_theme_font_size_override("font_size", 18)
	_lbl_stars.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	debt_box.add_child(_lbl_stars)


func _build_stats_row(parent: VBoxContainer) -> void:
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	parent.add_child(stats_row)

	var moves_card := _make_card(Color(0.10, 0.13, 0.23))
	moves_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(moves_card)
	var moves_box := VBoxContainer.new()
	moves_card.add_child(moves_box)

	var moves_hdr := Label.new()
	moves_hdr.text = "MOVES LEFT"
	moves_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moves_hdr.add_theme_font_size_override("font_size", 11)
	moves_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	moves_box.add_child(moves_hdr)

	_lbl_moves = Label.new()
	_lbl_moves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_moves.add_theme_font_size_override("font_size", 28)
	moves_box.add_child(_lbl_moves)

	var paid_card := _make_card(Color(0.10, 0.13, 0.23))
	paid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(paid_card)
	var paid_box := VBoxContainer.new()
	paid_card.add_child(paid_box)

	var paid_hdr := Label.new()
	paid_hdr.text = "TOTAL PAID"
	paid_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paid_hdr.add_theme_font_size_override("font_size", 11)
	paid_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	paid_box.add_child(paid_hdr)

	_lbl_paid_total = Label.new()
	_lbl_paid_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_paid_total.add_theme_font_size_override("font_size", 22)
	_lbl_paid_total.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	paid_box.add_child(_lbl_paid_total)


func _build_guide_card(
	parent: VBoxContainer,
	tex_snowball: Texture2D,
	tex_bomb: Texture2D,
	tex_avalanche: Texture2D,
) -> void:
	var guide_card := _make_card(Color(0.10, 0.13, 0.23))
	parent.add_child(guide_card)
	var guide_box := VBoxContainer.new()
	guide_box.add_theme_constant_override("separation", 6)
	guide_card.add_child(guide_box)

	var guide_hdr := Label.new()
	guide_hdr.text = "POWER-UPS"
	guide_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_hdr.add_theme_font_size_override("font_size", 11)
	guide_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	guide_box.add_child(guide_hdr)

	guide_box.add_child(_make_legend_row(tex_snowball, "4-Match: Snowball (Row/Col)"))
	guide_box.add_child(_make_legend_row(tex_bomb, "L/T-Match: Budget Bomb (3x3)"))
	guide_box.add_child(_make_legend_row(tex_avalanche, "5-Match: Avalanche (All Color)"))


func _build_action_buttons(parent: VBoxContainer) -> void:
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	parent.add_child(btn_row)

	var btn_restart := _make_button("Restart", Vector2(0, 32))
	btn_restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_restart.pressed.connect(func() -> void: restart_requested.emit())
	btn_row.add_child(btn_restart)

	var btn_hint := _make_button("Hint", Vector2(0, 32))
	btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hint.pressed.connect(func() -> void: hint_requested.emit())
	btn_row.add_child(btn_hint)

	_btn_mute = _make_button("SFX", Vector2(0, 32))
	_btn_mute.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mute.pressed.connect(func() -> void: mute_toggled.emit())
	btn_row.add_child(_btn_mute)

	_btn_music = _make_button("Music", Vector2(0, 32))
	_btn_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_music.pressed.connect(func() -> void: music_toggled.emit())
	btn_row.add_child(_btn_music)


func _build_save_row(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	_lbl_save_status = Label.new()
	_lbl_save_status.text = "Local Save"
	_lbl_save_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_save_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_save_status.add_theme_font_size_override("font_size", 12)
	_lbl_save_status.add_theme_color_override("font_color", Color(0.68, 0.78, 0.94))
	row.add_child(_lbl_save_status)

	_btn_sign_in = _make_button("Sign In", Vector2(88, 28))
	_btn_sign_in.pressed.connect(func() -> void: sign_in_requested.emit())
	row.add_child(_btn_sign_in)


func _build_overlay() -> void:
	_overlay_panel = PanelContainer.new()
	_overlay_panel.position = Vector2(442.0, 178.0)
	_overlay_panel.size = Vector2(420.0, 280.0)
	_overlay_panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.14, 0.26, 0.97)
	st.border_color = Color(1.0, 0.84, 0.26, 0.92)
	st.set_border_width_all(3)
	st.set_corner_radius_all(20)
	st.set_content_margin_all(24)
	_overlay_panel.add_theme_stylebox_override("panel", st)
	add_child(_overlay_panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_overlay_panel.add_child(box)

	_overlay_title = Label.new()
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 30)
	_overlay_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	box.add_child(_overlay_title)

	_overlay_stars = Label.new()
	_overlay_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_stars.add_theme_font_size_override("font_size", 32)
	_overlay_stars.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	box.add_child(_overlay_stars)

	_overlay_body = Label.new()
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	_overlay_body.add_theme_font_size_override("font_size", 15)
	_overlay_body.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	box.add_child(_overlay_body)

	_overlay_primary_btn = _make_button("Next Level", Vector2(200, 44))
	_overlay_primary_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_overlay_primary_btn)


func set_level_header(level_text: String, subtitle: String) -> void:
	_lbl_level.text = level_text
	_lbl_subtitle.text = subtitle
	_lbl_combo.text = "Match 3+ to crush debt!"


func set_combo_text(text: String) -> void:
	_lbl_combo.text = text


func set_muted_label(is_muted: bool) -> void:
	_btn_mute.text = "SFX Off" if is_muted else "SFX"


func set_music_label(is_muted: bool) -> void:
	_btn_music.text = "BGM Off" if is_muted else "Music"


func set_save_status(is_signed_in: bool, text: String) -> void:
	_lbl_save_status.text = text
	if is_signed_in:
		_lbl_save_status.add_theme_color_override("font_color", Color(0.32, 0.95, 0.58))
		_btn_sign_in.visible = false
	else:
		_lbl_save_status.add_theme_color_override("font_color", Color(0.72, 0.80, 0.95))
		_btn_sign_in.visible = OS.has_feature("web")


func update_stats(debt_goal: int, debt_paid: int, moves_left: int, stars_text: String) -> void:
	var remaining := maxi(0, debt_goal - debt_paid)
	_lbl_debt_remaining.text = DebtCrushLevels.format_dollars(remaining)
	_lbl_paid_total.text = DebtCrushLevels.format_dollars(debt_paid)
	_lbl_moves.text = str(moves_left)
	if moves_left <= 5:
		_lbl_moves.add_theme_color_override("font_color", Color(1.0, 0.36, 0.38))
	else:
		_lbl_moves.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	_progress_bar.max_value = float(debt_goal)
	_progress_bar.value = float(mini(debt_paid, debt_goal))
	_lbl_stars.text = stars_text


func hide_overlay() -> void:
	_overlay_panel.visible = false


func show_overlay(
	title: String,
	stars_text: String,
	body: String,
	btn_text: String,
	cb: Callable,
) -> void:
	_overlay_title.text = title
	_overlay_stars.text = stars_text
	_overlay_body.text = body
	_overlay_primary_btn.text = btn_text
	for conn in _overlay_primary_btn.pressed.get_connections():
		_overlay_primary_btn.pressed.disconnect(conn["callable"])
	_overlay_primary_btn.pressed.connect(cb)
	_overlay_panel.visible = true


func _make_card(bg_color: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg_color
	st.set_corner_radius_all(12)
	st.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", st)
	return card


func _make_legend_row(tex: Texture2D, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(26, 26)
	row.add_child(icon)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	row.add_child(lbl)
	return row


func _make_button(label_text: String, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = min_sz
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.22, 0.28, 0.46)
	normal.set_corner_radius_all(10)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.30, 0.38, 0.60)
	hover.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	return btn
