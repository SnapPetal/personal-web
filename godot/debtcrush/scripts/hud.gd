class_name DebtCrushHud
extends Control

signal prev_level_requested
signal next_level_requested
signal restart_requested
signal hint_requested
signal mute_toggled
signal music_toggled
signal sign_in_requested
signal sign_out_requested
signal hammer_requested
signal extra_moves_requested
signal shuffle_requested

var _main_panel: PanelContainer
var _main_vbox: VBoxContainer
var _bottom_panel: PanelContainer
var _bottom_vbox: VBoxContainer
var _title_lbl: Label
var _btn_prev: Button
var _btn_next: Button
var _lbl_level: Label
var _lbl_subtitle: Label
var _lbl_debt_hdr: Label
var _lbl_debt_remaining: Label
var _lbl_moves_hdr: Label
var _lbl_moves: Label
var _lbl_paid_hdr: Label
var _lbl_paid_total: Label
var _lbl_hustle: Label
var _hustle_bar: ProgressBar
var _hustle_fill: StyleBoxFlat
var _lbl_combo: Label
var _lbl_stars: Label
var _lbl_objective: Label
var _lbl_save_status: Label
var _btn_sign_in: Button
var _btn_sign_out: Button
var _progress_bar: ProgressBar
var _btn_mute: Button
var _btn_music: Button
var _guide_card: PanelContainer
var _booster_row: HBoxContainer
var _btn_hammer: Button
var _btn_extra_moves: Button
var _btn_shuffle: Button
var _btn_row: HBoxContainer
var _save_row: HBoxContainer
var _overlay_scrim: ColorRect
var _overlay_panel: PanelContainer
var _overlay_title: Label
var _overlay_body: Label
var _overlay_stars: Label
var _overlay_primary_btn: Button
var _progress_tween: Tween


func setup(tex_snowball: Texture2D, tex_bomb: Texture2D, tex_avalanche: Texture2D) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel(tex_snowball, tex_bomb, tex_avalanche)
	_build_bottom_panel()
	_build_overlay()


func _build_panel(
	tex_snowball: Texture2D,
	tex_bomb: Texture2D,
	tex_avalanche: Texture2D,
) -> void:
	_main_panel = PanelContainer.new()
	_main_panel.position = Vector2(24.0, 16.0)
	_main_panel.size = Vector2(332.0, 608.0)
	_main_panel.add_theme_stylebox_override("panel", _make_panel_style(12))
	add_child(_main_panel)

	_main_vbox = VBoxContainer.new()
	_main_vbox.add_theme_constant_override("separation", 6)
	_main_panel.add_child(_main_vbox)

	_title_lbl = Label.new()
	_title_lbl.text = "DEBT CRUSH"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.30))
	_main_vbox.add_child(_title_lbl)

	var level_row := HBoxContainer.new()
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.add_theme_constant_override("separation", 8)
	_main_vbox.add_child(level_row)

	_btn_prev = _make_button("<", Vector2(36, 32))
	_btn_prev.pressed.connect(func() -> void: prev_level_requested.emit())
	level_row.add_child(_btn_prev)

	_lbl_level = Label.new()
	_lbl_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_level.add_theme_font_size_override("font_size", 15)
	_lbl_level.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	level_row.add_child(_lbl_level)

	_btn_next = _make_button(">", Vector2(36, 32))
	_btn_next.pressed.connect(func() -> void: next_level_requested.emit())
	level_row.add_child(_btn_next)

	_lbl_subtitle = Label.new()
	_lbl_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_subtitle.add_theme_font_size_override("font_size", 12)
	_lbl_subtitle.add_theme_color_override("font_color", Color(0.68, 0.76, 0.92))
	_main_vbox.add_child(_lbl_subtitle)

	_build_debt_card(_main_vbox)
	_build_stats_row(_main_vbox)
	_build_hustle_bar(_main_vbox)

	_lbl_combo = Label.new()
	_lbl_combo.text = "Match 3+ to crush debt!"
	_lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_combo.add_theme_font_size_override("font_size", 14)
	_lbl_combo.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	_main_vbox.add_child(_lbl_combo)

	_build_guide_card(_main_vbox, tex_snowball, tex_bomb, tex_avalanche)
	_build_booster_row(_main_vbox)
	_build_action_buttons(_main_vbox)
	_build_save_row(_main_vbox)


func _build_bottom_panel() -> void:
	_bottom_panel = PanelContainer.new()
	_bottom_panel.visible = false
	_bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(12))
	add_child(_bottom_panel)

	_bottom_vbox = VBoxContainer.new()
	_bottom_vbox.add_theme_constant_override("separation", 10)
	_bottom_panel.add_child(_bottom_vbox)


func _make_panel_style(margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.15, 0.27, 0.96)
	style.border_color = Color(0.36, 0.48, 0.78, 0.72)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(margin)
	style.shadow_color = Color(0.02, 0.03, 0.08, 0.55)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 6)
	return style


func _build_debt_card(parent: VBoxContainer) -> void:
	var debt_card := _make_card(Color(0.10, 0.13, 0.23))
	parent.add_child(debt_card)
	var debt_box := VBoxContainer.new()
	debt_box.add_theme_constant_override("separation", 3)
	debt_card.add_child(debt_box)

	_lbl_debt_hdr = Label.new()
	_lbl_debt_hdr.text = "DEBT REMAINING"
	_lbl_debt_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_debt_hdr.add_theme_font_size_override("font_size", 11)
	_lbl_debt_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	debt_box.add_child(_lbl_debt_hdr)

	_lbl_debt_remaining = Label.new()
	_lbl_debt_remaining.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_debt_remaining.add_theme_font_size_override("font_size", 32)
	_lbl_debt_remaining.add_theme_color_override("font_color", Color(0.32, 0.95, 0.58))
	debt_box.add_child(_lbl_debt_remaining)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 16)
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
	_lbl_stars.add_theme_font_size_override("font_size", 17)
	_lbl_stars.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	debt_box.add_child(_lbl_stars)

	_lbl_objective = Label.new()
	_lbl_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_objective.visible = false
	_lbl_objective.add_theme_font_size_override("font_size", 13)
	_lbl_objective.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
	debt_box.add_child(_lbl_objective)


func _build_stats_row(parent: VBoxContainer) -> void:
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	parent.add_child(stats_row)

	var moves_card := _make_card(Color(0.10, 0.13, 0.23))
	moves_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(moves_card)
	var moves_box := VBoxContainer.new()
	moves_card.add_child(moves_box)

	_lbl_moves_hdr = Label.new()
	_lbl_moves_hdr.text = "MOVES LEFT"
	_lbl_moves_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_moves_hdr.add_theme_font_size_override("font_size", 11)
	_lbl_moves_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	moves_box.add_child(_lbl_moves_hdr)

	_lbl_moves = Label.new()
	_lbl_moves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_moves.add_theme_font_size_override("font_size", 28)
	moves_box.add_child(_lbl_moves)

	var paid_card := _make_card(Color(0.10, 0.13, 0.23))
	paid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(paid_card)
	var paid_box := VBoxContainer.new()
	paid_card.add_child(paid_box)

	_lbl_paid_hdr = Label.new()
	_lbl_paid_hdr.text = "TOTAL PAID"
	_lbl_paid_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_paid_hdr.add_theme_font_size_override("font_size", 11)
	_lbl_paid_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	paid_box.add_child(_lbl_paid_hdr)

	_lbl_paid_total = Label.new()
	_lbl_paid_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_paid_total.add_theme_font_size_override("font_size", 22)
	_lbl_paid_total.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	paid_box.add_child(_lbl_paid_total)


func _build_hustle_bar(parent: VBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	parent.add_child(box)

	_lbl_hustle = Label.new()
	_lbl_hustle.text = "SIDE HUSTLE: 0%"
	_lbl_hustle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_hustle.add_theme_font_size_override("font_size", 11)
	_lbl_hustle.add_theme_color_override("font_color", Color(0.68, 0.84, 1.0))
	box.add_child(_lbl_hustle)

	_hustle_bar = ProgressBar.new()
	_hustle_bar.custom_minimum_size = Vector2(0, 10)
	_hustle_bar.max_value = 100.0
	_hustle_bar.value = 0.0
	_hustle_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.16, 0.20, 0.34)
	bg.set_corner_radius_all(5)
	_hustle_fill = StyleBoxFlat.new()
	_hustle_fill.bg_color = Color(0.36, 0.72, 1.0)
	_hustle_fill.set_corner_radius_all(5)
	_hustle_bar.add_theme_stylebox_override("background", bg)
	_hustle_bar.add_theme_stylebox_override("fill", _hustle_fill)
	box.add_child(_hustle_bar)


func _build_guide_card(
	parent: VBoxContainer,
	tex_snowball: Texture2D,
	tex_bomb: Texture2D,
	tex_avalanche: Texture2D,
) -> void:
	_guide_card = _make_card(Color(0.10, 0.13, 0.23))
	parent.add_child(_guide_card)
	var guide_box := VBoxContainer.new()
	guide_box.add_theme_constant_override("separation", 6)
	_guide_card.add_child(guide_box)

	var guide_hdr := Label.new()
	guide_hdr.text = "POWER-UPS"
	guide_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_hdr.add_theme_font_size_override("font_size", 11)
	guide_hdr.add_theme_color_override("font_color", Color(0.66, 0.74, 0.90))
	guide_box.add_child(guide_hdr)

	guide_box.add_child(_make_legend_row(tex_snowball, "4-Match: Snowball (Row/Col)"))
	guide_box.add_child(_make_legend_row(tex_bomb, "L/T-Match: Budget Bomb (3x3)"))
	guide_box.add_child(_make_legend_row(tex_avalanche, "5-Match: Avalanche (All Color)"))

	var combo_tip := Label.new()
	combo_tip.text = "Swap any 2 Power-Ups for Super Combos!"
	combo_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_tip.add_theme_font_size_override("font_size", 11)
	combo_tip.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	guide_box.add_child(combo_tip)


func _build_booster_row(parent: VBoxContainer) -> void:
	_booster_row = HBoxContainer.new()
	_booster_row.add_theme_constant_override("separation", 6)
	parent.add_child(_booster_row)

	_btn_hammer = _make_pill_button(
		"Hammer (1)",
		Vector2(0, 32),
		Color(0.45, 0.30, 0.12),
		Color(0.60, 0.40, 0.16),
		Color(1.0, 0.78, 0.28, 0.85),
	)
	_btn_hammer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_hammer.pressed.connect(func() -> void: hammer_requested.emit())
	_booster_row.add_child(_btn_hammer)

	_btn_extra_moves = _make_pill_button(
		"+5 Moves (1)",
		Vector2(0, 32),
		Color(0.12, 0.42, 0.30),
		Color(0.16, 0.56, 0.40),
		Color(0.36, 0.92, 0.64, 0.85),
	)
	_btn_extra_moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_extra_moves.pressed.connect(func() -> void: extra_moves_requested.emit())
	_booster_row.add_child(_btn_extra_moves)

	_btn_shuffle = _make_pill_button(
		"Shuffle (1)",
		Vector2(0, 32),
		Color(0.16, 0.32, 0.52),
		Color(0.22, 0.44, 0.68),
		Color(0.46, 0.84, 1.0, 0.85),
	)
	_btn_shuffle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_shuffle.pressed.connect(func() -> void: shuffle_requested.emit())
	_booster_row.add_child(_btn_shuffle)


func _build_action_buttons(parent: VBoxContainer) -> void:
	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 8)
	parent.add_child(_btn_row)

	var btn_restart := _make_button("Restart", Vector2(0, 32))
	btn_restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_restart.pressed.connect(func() -> void: restart_requested.emit())
	_btn_row.add_child(btn_restart)

	var btn_hint := _make_button("Hint", Vector2(0, 32))
	btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hint.pressed.connect(func() -> void: hint_requested.emit())
	_btn_row.add_child(btn_hint)

	_btn_mute = _make_button("SFX", Vector2(0, 32))
	_btn_mute.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mute.pressed.connect(func() -> void: mute_toggled.emit())
	_btn_row.add_child(_btn_mute)

	_btn_music = _make_button("Music", Vector2(0, 32))
	_btn_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_music.pressed.connect(func() -> void: music_toggled.emit())
	_btn_row.add_child(_btn_music)


func _build_save_row(parent: VBoxContainer) -> void:
	_save_row = HBoxContainer.new()
	_save_row.add_theme_constant_override("separation", 8)
	parent.add_child(_save_row)

	_lbl_save_status = Label.new()
	_lbl_save_status.text = "Local Save"
	_lbl_save_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_save_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_save_status.add_theme_font_size_override("font_size", 12)
	_lbl_save_status.add_theme_color_override("font_color", Color(0.68, 0.78, 0.94))
	_save_row.add_child(_lbl_save_status)

	_btn_sign_in = _make_pill_button(
		"Sign In",
		Vector2(104, 34),
		Color(0.13, 0.58, 0.39),
		Color(0.17, 0.70, 0.48),
		Color(0.38, 0.94, 0.66, 0.85),
	)
	_btn_sign_in.pressed.connect(func() -> void: sign_in_requested.emit())
	_save_row.add_child(_btn_sign_in)

	_btn_sign_out = _make_pill_button(
		"Sign Out",
		Vector2(104, 34),
		Color(0.34, 0.20, 0.28),
		Color(0.46, 0.25, 0.35),
		Color(0.86, 0.48, 0.58, 0.75),
	)
	_btn_sign_out.visible = false
	_btn_sign_out.pressed.connect(func() -> void: sign_out_requested.emit())
	_save_row.add_child(_btn_sign_out)


func _build_overlay() -> void:
	_overlay_scrim = ColorRect.new()
	_overlay_scrim.color = Color(0.03, 0.04, 0.10, 0.58)
	_overlay_scrim.visible = false
	_overlay_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay_scrim)

	_overlay_panel = PanelContainer.new()
	_overlay_panel.position = Vector2(442.0, 178.0)
	_overlay_panel.size = Vector2(420.0, 280.0)
	_overlay_panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.13, 0.25, 0.98)
	st.border_color = Color(1.0, 0.84, 0.26, 0.95)
	st.set_border_width_all(3)
	st.set_corner_radius_all(22)
	st.set_content_margin_all(24)
	st.shadow_color = Color(0.0, 0.0, 0.04, 0.72)
	st.shadow_size = 24
	st.shadow_offset = Vector2(0, 10)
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
	_overlay_stars.add_theme_font_size_override("font_size", 28)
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


static func compute_layout(vp: Vector2, grid_size: int) -> Dictionary:
	var is_portrait := vp.y > vp.x * 1.05
	var ui_scale := clampf(vp.x / 440.0, 1.0, 2.4) if is_portrait else 1.0
	var top_h := 292.0 * ui_scale
	var bottom_h := 152.0 * ui_scale
	var cell_size := 66.0
	var board_origin := Vector2(388.0, 56.0)
	var panel_w := 332.0
	if is_portrait:
		var pad := 16.0 * ui_scale
		var gap := 16.0 * ui_scale
		var avail_w := vp.x - pad * 2.0
		var avail_h := vp.y - top_h - bottom_h - gap * 2.0 - pad * 1.5
		var board_px := maxf(240.0, minf(avail_w, avail_h))
		cell_size = floorf(board_px / float(grid_size))
		var actual_px := cell_size * float(grid_size)
		var stack_h := top_h + gap + actual_px + gap + bottom_h
		var start_y := maxf(pad * 0.6, (vp.y - stack_h) * 0.5)
		board_origin = Vector2(
			(vp.x - actual_px) * 0.5,
			start_y + top_h + gap,
		)
	else:
		var is_wide_mobile := (vp.x / maxf(vp.y, 1.0)) > 1.75
		panel_w = clampf(vp.x * 0.37, 332.0, 460.0) if is_wide_mobile else 332.0
		var gap := 28.0
		var margin := 18.0
		var avail_h := vp.y - margin * 2.0 - 24.0
		var avail_w := vp.x - panel_w - gap - margin * 2.0 - 24.0
		var board_px := clampf(minf(avail_w, avail_h), 320.0, 584.0)
		cell_size = floorf(board_px / float(grid_size))
		var actual_px := cell_size * float(grid_size)
		var total_w := panel_w + gap + actual_px
		var left_x := maxf(margin, (vp.x - total_w) * 0.5)
		board_origin = Vector2(
			left_x + panel_w + gap, maxf(margin + 12.0, (vp.y - actual_px) * 0.5)
		)
	return {
		"is_portrait": is_portrait,
		"ui_scale": ui_scale,
		"cell_size": cell_size,
		"board_origin": board_origin,
		"board_px": cell_size * float(grid_size),
		"panel_w": panel_w,
		"top_h": top_h,
		"bottom_h": bottom_h,
	}


func apply_layout(
	vp: Vector2,
	is_portrait: bool,
	board_origin: Vector2,
	board_px: float,
	top_h: float,
	bottom_h: float,
) -> void:
	if is_portrait:
		var s := clampf(vp.x / 440.0, 1.0, 2.4)
		var pad := 16.0 * s
		var gap := 16.0 * s
		_guide_card.visible = false
		_lbl_subtitle.visible = false
		_apply_font_scale(s, true)
		_reparent_row(_booster_row, _bottom_vbox)
		_reparent_row(_btn_row, _bottom_vbox)
		_reparent_row(_save_row, _bottom_vbox)
		_set_action_button_style(38.0 * s, int(14.0 * s))
		_btn_prev.custom_minimum_size = Vector2(38.0 * s, 34.0 * s)
		_btn_next.custom_minimum_size = Vector2(38.0 * s, 34.0 * s)
		_progress_bar.custom_minimum_size = Vector2(0, 16.0 * s)
		_main_panel.position = Vector2(pad, board_origin.y - top_h - gap)
		_main_panel.size = Vector2(vp.x - pad * 2.0, top_h)
		_bottom_panel.visible = true
		_bottom_panel.position = Vector2(pad, board_origin.y + board_px + gap)
		_bottom_panel.size = Vector2(vp.x - pad * 2.0, bottom_h)
		_apply_overlay_layout(board_origin, board_px, vp, s)
	else:
		var is_wide_mobile := (vp.x / maxf(vp.y, 1.0)) > 1.75
		var ls := 1.18 if is_wide_mobile else 1.0
		var panel_w := clampf(vp.x * 0.37, 332.0, 460.0) if is_wide_mobile else 332.0
		var panel_h := minf(vp.y - 28.0, 608.0)
		_guide_card.visible = not is_wide_mobile and panel_h >= 600.0
		_lbl_subtitle.visible = not is_wide_mobile
		_apply_font_scale(ls, false)
		_reparent_row(_booster_row, _main_vbox)
		_reparent_row(_btn_row, _main_vbox)
		_reparent_row(_save_row, _main_vbox)
		_set_action_button_style(38.0 if is_wide_mobile else 32.0, int(14.0 * ls))
		_btn_prev.custom_minimum_size = Vector2(40.0 * ls, 34.0 * ls)
		_btn_next.custom_minimum_size = Vector2(40.0 * ls, 34.0 * ls)
		_progress_bar.custom_minimum_size = Vector2(0, 16.0 * ls)
		_bottom_panel.visible = false
		var panel_x := maxf(16.0, board_origin.x - panel_w - 28.0)
		var panel_y := maxf(14.0, (vp.y - panel_h) * 0.5)
		_main_panel.position = Vector2(panel_x, panel_y)
		_main_panel.size = Vector2(panel_w, panel_h)
		_apply_overlay_layout(board_origin, board_px, vp, ls)


func _apply_font_scale(s: float, compact_title: bool) -> void:
	_title_lbl.add_theme_font_size_override("font_size", int((24.0 if compact_title else 30.0) * s))
	_lbl_level.add_theme_font_size_override("font_size", int(16.0 * s))
	_lbl_debt_hdr.add_theme_font_size_override("font_size", int(12.0 * s))
	_lbl_debt_remaining.add_theme_font_size_override("font_size", int(30.0 * s))
	_lbl_moves_hdr.add_theme_font_size_override("font_size", int(12.0 * s))
	_lbl_moves.add_theme_font_size_override("font_size", int(26.0 * s))
	_lbl_paid_hdr.add_theme_font_size_override("font_size", int(12.0 * s))
	_lbl_paid_total.add_theme_font_size_override("font_size", int(21.0 * s))
	_lbl_hustle.add_theme_font_size_override("font_size", int(11.0 * s))
	_lbl_combo.add_theme_font_size_override("font_size", int(14.0 * s))
	_lbl_stars.add_theme_font_size_override("font_size", int(16.0 * s))
	_lbl_objective.add_theme_font_size_override("font_size", int(14.0 * s))
	_lbl_save_status.add_theme_font_size_override("font_size", int(13.0 * s))
	_btn_prev.add_theme_font_size_override("font_size", int(16.0 * s))
	_btn_next.add_theme_font_size_override("font_size", int(16.0 * s))


func _apply_overlay_layout(board_origin: Vector2, board_px: float, vp: Vector2, s: float) -> void:
	if _overlay_scrim != null:
		_overlay_scrim.position = Vector2.ZERO
		_overlay_scrim.size = vp
	var overlay_w := minf(board_px * 0.92, vp.x - 32.0)
	var overlay_h := minf(board_px * 0.72, 260.0 * s)
	_overlay_panel.size = Vector2(overlay_w, overlay_h)
	_overlay_panel.pivot_offset = Vector2(overlay_w * 0.5, overlay_h * 0.5)
	_overlay_panel.position = Vector2(
		board_origin.x + (board_px - overlay_w) * 0.5,
		board_origin.y + (board_px - overlay_h) * 0.5,
	)
	_overlay_title.add_theme_font_size_override("font_size", int(28.0 * s))
	_overlay_stars.add_theme_font_size_override("font_size", int(24.0 * s))
	_overlay_body.add_theme_font_size_override("font_size", int(15.0 * s))
	_overlay_primary_btn.custom_minimum_size = Vector2(180.0 * s, 42.0 * s)
	_overlay_primary_btn.add_theme_font_size_override("font_size", int(15.0 * s))


func _reparent_row(row: Control, target: VBoxContainer) -> void:
	if row.get_parent() == target:
		return
	if row.get_parent() != null:
		row.get_parent().remove_child(row)
	target.add_child(row)


func _set_action_button_style(h: float, font_sz: int) -> void:
	for child in _booster_row.get_children():
		if child is Button:
			var bb := child as Button
			bb.custom_minimum_size.y = h
			bb.add_theme_font_size_override("font_size", maxi(11, font_sz - 2))
	for child in _btn_row.get_children():
		if child is Button:
			var b := child as Button
			b.custom_minimum_size.y = h
			b.add_theme_font_size_override("font_size", font_sz)
	var auth_w := maxf(108.0, float(font_sz) * 7.2)
	for auth_btn in [_btn_sign_in, _btn_sign_out]:
		var ab: Button = auth_btn
		ab.custom_minimum_size = Vector2(auth_w, h)
		ab.add_theme_font_size_override("font_size", font_sz)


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


func update_boosters(
	hammer_left: int,
	moves_left: int,
	shuffle_left: int,
	hammer_armed: bool,
) -> void:
	_btn_hammer.text = "Tap Tile!" if hammer_armed else "Hammer (%d)" % hammer_left
	_btn_hammer.disabled = hammer_left <= 0 and not hammer_armed
	if hammer_armed:
		_btn_hammer.modulate = Color(1.25, 1.15, 0.72)
	elif hammer_left <= 0:
		_btn_hammer.modulate = Color(0.55, 0.55, 0.62)
	else:
		_btn_hammer.modulate = Color.WHITE

	_btn_extra_moves.text = "+5 Moves (%d)" % moves_left
	_btn_extra_moves.disabled = moves_left <= 0
	_btn_extra_moves.modulate = Color(0.55, 0.55, 0.62) if moves_left <= 0 else Color.WHITE

	_btn_shuffle.text = "Shuffle (%d)" % shuffle_left
	_btn_shuffle.disabled = shuffle_left <= 0
	_btn_shuffle.modulate = Color(0.55, 0.55, 0.62) if shuffle_left <= 0 else Color.WHITE


func update_hustle(charge: int, max_charge: int, active_moves: int, max_moves: int) -> void:
	if active_moves > 0:
		_lbl_hustle.text = "SIDE HUSTLE 2x PAYOFF! (%d moves)" % active_moves
		_lbl_hustle.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
		_hustle_fill.bg_color = Color(1.0, 0.82, 0.22)
		_hustle_bar.max_value = float(maxi(1, max_moves))
		_hustle_bar.value = float(active_moves)
	else:
		var pct := int(
			roundf(100.0 * float(clampi(charge, 0, max_charge)) / float(maxi(1, max_charge)))
		)
		_lbl_hustle.text = "SIDE HUSTLE: %d%%" % pct
		_lbl_hustle.add_theme_color_override("font_color", Color(0.68, 0.84, 1.0))
		_hustle_fill.bg_color = Color(0.36, 0.72, 1.0)
		_hustle_bar.max_value = float(maxi(1, max_charge))
		_hustle_bar.value = float(clampi(charge, 0, max_charge))


func set_objective_text(text: String, all_cleared: bool) -> void:
	_lbl_objective.visible = not text.is_empty()
	_lbl_objective.text = text
	if all_cleared:
		_lbl_objective.add_theme_color_override("font_color", Color(0.32, 0.95, 0.58))
	else:
		_lbl_objective.add_theme_color_override("font_color", Color(1.0, 0.74, 0.30))


func set_save_status(is_signed_in: bool, text: String) -> void:
	_lbl_save_status.text = text
	if is_signed_in:
		_lbl_save_status.add_theme_color_override("font_color", Color(0.32, 0.95, 0.58))
		_btn_sign_in.visible = false
		_btn_sign_out.visible = OS.has_feature("web")
	else:
		_lbl_save_status.add_theme_color_override("font_color", Color(0.72, 0.80, 0.95))
		_btn_sign_in.visible = OS.has_feature("web")
		_btn_sign_out.visible = false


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
	var target_val := float(mini(debt_paid, debt_goal))
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	if debt_paid == 0:
		_progress_bar.value = 0.0
	else:
		_progress_tween = create_tween()
		_progress_tween.tween_property(_progress_bar, "value", target_val, 0.26).set_ease(
			Tween.EASE_OUT
		)
	_lbl_stars.text = stars_text


func hide_overlay() -> void:
	if _overlay_scrim != null:
		_overlay_scrim.visible = false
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
	if _overlay_scrim != null:
		_overlay_scrim.visible = true
		_overlay_scrim.modulate.a = 0.0
	_overlay_panel.visible = true
	_overlay_panel.pivot_offset = _overlay_panel.size * 0.5
	_overlay_panel.scale = Vector2(0.82, 0.82)
	_overlay_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	if _overlay_scrim != null:
		tw.tween_property(_overlay_scrim, "modulate:a", 1.0, 0.22)
	(
		tw
		. tween_property(_overlay_panel, "scale", Vector2.ONE, 0.26)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	tw.tween_property(_overlay_panel, "modulate:a", 1.0, 0.20)


func _make_card(bg_color: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg_color
	st.set_corner_radius_all(12)
	st.set_content_margin_all(8)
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


func _make_pill_button(
	label_text: String,
	min_sz: Vector2,
	bg_normal: Color,
	bg_hover: Color,
	border_col: Color,
) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = min_sz
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_normal
	normal.border_color = border_col
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_hover
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color(0.98, 1.0, 0.99))
	return btn
