class_name DebtCrushFx
extends Node2D


func spawn_popup(world_pos: Vector2, text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = world_pos - Vector2(110.0, 18.0)
	lbl.size = Vector2(220.0, 34.0)
	lbl.pivot_offset = Vector2(110.0, 17.0)
	lbl.scale = Vector2(0.55, 0.55)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.10, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tw.tween_property(lbl, "position:y", lbl.position.y - 48.0, 0.78).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.52).set_delay(0.28)
	tw.chain().tween_callback(lbl.queue_free)


func spawn_burst(world_pos: Vector2, color: Color) -> void:
	var burst := _SparkBurst.new()
	burst.position = world_pos
	burst.setup(color, 10)
	add_child(burst)


func spawn_confetti(board_origin: Vector2, board_px: float) -> void:
	var confetti := _ConfettiShower.new()
	confetti.setup(board_origin, board_px)
	add_child(confetti)


func spawn_beam(
	board_origin: Vector2,
	cell_size: float,
	grid_size: int,
	center: Vector2,
	horizontal: bool,
) -> void:
	var outer := ColorRect.new()
	outer.color = Color(0.38, 0.90, 1.0, 0.55)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var core := ColorRect.new()
	core.color = Color(0.95, 1.0, 1.0, 0.95)
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		outer.position = Vector2(board_origin.x, center.y - 16.0)
		outer.size = Vector2(cell_size * float(grid_size), 32.0)
		core.position = Vector2(board_origin.x, center.y - 5.0)
		core.size = Vector2(cell_size * float(grid_size), 10.0)
	else:
		outer.position = Vector2(center.x - 16.0, board_origin.y)
		outer.size = Vector2(32.0, cell_size * float(grid_size))
		core.position = Vector2(center.x - 5.0, board_origin.y)
		core.size = Vector2(10.0, cell_size * float(grid_size))
	add_child(outer)
	add_child(core)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(
		func() -> void:
			outer.queue_free()
			core.queue_free()
	)


func spawn_shockwave(world_pos: Vector2, max_radius: float, color: Color) -> void:
	var ring := _ShockwaveRing.new()
	ring.position = world_pos
	ring.setup(max_radius, color)
	add_child(ring)


func spawn_lightning(from_pos: Vector2, to_pos: Vector2, color: Color) -> void:
	var bolt := Line2D.new()
	bolt.width = 4.0
	bolt.default_color = color
	bolt.begin_cap_mode = Line2D.LINE_CAP_ROUND
	bolt.end_cap_mode = Line2D.LINE_CAP_ROUND
	var mid := (from_pos + to_pos) * 0.5
	var dir := (to_pos - from_pos).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var jitter := randf_range(-16.0, 16.0)
	bolt.add_point(from_pos)
	bolt.add_point(mid + perp * jitter)
	bolt.add_point(to_pos)
	add_child(bolt)
	var tw := create_tween()
	tw.tween_property(bolt, "modulate:a", 0.0, 0.30).set_delay(0.08)
	tw.tween_callback(bolt.queue_free)


func spawn_board_flash(board_origin: Vector2, board_px: float, color: Color) -> void:
	var flash := ColorRect.new()
	flash.position = board_origin
	flash.size = Vector2(board_px, board_px)
	flash.color = Color(color.r, color.g, color.b, 0.55)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.36).set_ease(Tween.EASE_OUT)
	tw.tween_callback(flash.queue_free)


static func create_ambient_bg(vp_size: Vector2) -> Node2D:
	var bg := _AmbientBackground.new()
	bg.setup(vp_size)
	return bg


static func create_backdrop(origin: Vector2, grid_size: int, cell_size: float) -> Node2D:
	var backdrop := _BoardBackdrop.new()
	backdrop.setup(origin, grid_size, cell_size)
	return backdrop


static func create_ice_pad(hp: int, cell_size: float) -> Node2D:
	var pad := _IcePad.new()
	pad.setup(hp, cell_size)
	return pad


class _IcePad:
	extends Node2D

	var _hp: int = 2
	var _cell_size: float = 66.0

	func setup(hp: int, cell_size: float) -> void:
		_hp = hp
		_cell_size = cell_size
		queue_redraw()

	func _draw() -> void:
		if _hp <= 0:
			return
		var half := (_cell_size - 4.0) * 0.5
		var rect := Rect2(Vector2(-half, -half), Vector2(half * 2.0, half * 2.0))
		if _hp >= 2:
			draw_rect(rect, Color(0.18, 0.72, 0.98, 0.82), true)
			draw_rect(rect.grow(-3.0), Color(0.45, 0.88, 1.0, 0.45), true)
			draw_rect(rect, Color(0.84, 0.98, 1.0, 0.95), false, 3.0)
			var shine := PackedVector2Array(
				[
					Vector2(-half + 4.0, -half + 4.0),
					Vector2(-half + half * 0.85, -half + 4.0),
					Vector2(-half + 4.0, -half + half * 0.85),
				]
			)
			draw_colored_polygon(shine, Color(1.0, 1.0, 1.0, 0.32))
		else:
			draw_rect(rect, Color(0.24, 0.76, 1.0, 0.38), true)
			draw_rect(rect, Color(0.74, 0.95, 1.0, 0.72), false, 2.0)
			draw_line(
				Vector2(-half + 6.0, -half + 6.0),
				Vector2(-4.0, -2.0),
				Color(0.92, 0.99, 1.0, 0.85),
				2.0,
			)
			draw_line(
				Vector2(half - 6.0, half - 6.0),
				Vector2(5.0, 4.0),
				Color(0.92, 0.99, 1.0, 0.85),
				2.0,
			)


class _BoardBackdrop:
	extends Node2D

	var _origin: Vector2 = Vector2.ZERO
	var _grid_size: int = 8
	var _cell_size: float = 66.0
	var _hover_cell: Vector2i = Vector2i(-1, -1)
	var _hammer_armed: bool = false
	var _hustle_active: bool = false
	var _time: float = 0.0

	func setup(origin: Vector2, grid_size: int, cell_size: float) -> void:
		_origin = origin
		_grid_size = grid_size
		_cell_size = cell_size
		queue_redraw()

	func set_hover(cell: Vector2i, hammer_armed: bool) -> void:
		if _hover_cell != cell or _hammer_armed != hammer_armed:
			_hover_cell = cell
			_hammer_armed = hammer_armed
			queue_redraw()

	func set_hustle_active(active: bool) -> void:
		if _hustle_active != active:
			_hustle_active = active
			queue_redraw()

	func _process(delta: float) -> void:
		if _hustle_active or (_hammer_armed and _hover_cell.x >= 0):
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var total := _cell_size * float(_grid_size)
		var frame_rect := Rect2(_origin - Vector2(14, 14), Vector2(total + 28, total + 28))

		# Outer soft shadow
		var shadow_sb := StyleBoxFlat.new()
		shadow_sb.bg_color = Color(0.02, 0.03, 0.08, 0.65)
		shadow_sb.set_corner_radius_all(22)
		draw_style_box(shadow_sb, Rect2(frame_rect.position + Vector2(0, 8), frame_rect.size))

		# Main board frame
		var frame_sb := StyleBoxFlat.new()
		frame_sb.bg_color = Color(0.13, 0.17, 0.30, 0.96)
		if _hustle_active:
			var pulse := 0.78 + 0.22 * sin(_time * 7.0)
			frame_sb.border_color = Color(1.0, 0.84, 0.24, pulse)
			frame_sb.set_border_width_all(4)
		else:
			frame_sb.border_color = Color(0.36, 0.50, 0.82, 0.82)
			frame_sb.set_border_width_all(3)
		frame_sb.set_corner_radius_all(20)
		draw_style_box(frame_sb, frame_rect)

		# Subtle top highlight line on frame
		draw_line(
			frame_rect.position + Vector2(22, 3),
			frame_rect.position + Vector2(frame_rect.size.x - 22, 3),
			Color(0.68, 0.82, 1.0, 0.25),
			2.0,
		)

		var light_sb := StyleBoxFlat.new()
		light_sb.bg_color = Color(0.16, 0.20, 0.34, 0.95)
		light_sb.set_corner_radius_all(9)
		var dark_sb := StyleBoxFlat.new()
		dark_sb.bg_color = Color(0.11, 0.14, 0.25, 0.95)
		dark_sb.set_corner_radius_all(9)

		for r in range(_grid_size):
			for c in range(_grid_size):
				var cell_rect := (
					Rect2(
						_origin + Vector2(float(c) * _cell_size, float(r) * _cell_size),
						Vector2(_cell_size, _cell_size),
					)
					. grow(-2.5)
				)
				var is_light := (r + c) % 2 == 0
				draw_style_box(light_sb if is_light else dark_sb, cell_rect)

		# Hover highlight or Hammer target reticle
		if (
			_hover_cell.x >= 0
			and _hover_cell.x < _grid_size
			and _hover_cell.y >= 0
			and _hover_cell.y < _grid_size
		):
			var hrect := (
				Rect2(
					(
						_origin
						+ Vector2(
							float(_hover_cell.x) * _cell_size, float(_hover_cell.y) * _cell_size
						)
					),
					Vector2(_cell_size, _cell_size),
				)
				. grow(-2.0)
			)
			var hsb := StyleBoxFlat.new()
			hsb.set_corner_radius_all(9)
			if _hammer_armed:
				var hp := 0.65 + 0.35 * sin(_time * 10.0)
				hsb.bg_color = Color(1.0, 0.78, 0.22, 0.24 * hp)
				hsb.border_color = Color(1.0, 0.84, 0.26, 0.95)
				hsb.set_border_width_all(3)
			else:
				hsb.bg_color = Color(0.65, 0.86, 1.0, 0.10)
				hsb.border_color = Color(0.72, 0.90, 1.0, 0.42)
				hsb.set_border_width_all(2)
			draw_style_box(hsb, hrect)


class _AmbientBackground:
	extends Node2D

	var _size: Vector2 = Vector2(960.0, 640.0)
	var _hustle_active: bool = false
	var _orbs: Array[Dictionary] = []

	func setup(vp_size: Vector2) -> void:
		_size = vp_size
		if _orbs.is_empty():
			for _i in range(18):
				(
					_orbs
					. append(
						{
							"pos":
							Vector2(
								randf() * maxf(vp_size.x, 960.0), randf() * maxf(vp_size.y, 640.0)
							),
							"radius": randf_range(16.0, 62.0),
							"speed": randf_range(8.0, 22.0),
							"drift": randf_range(-10.0, 10.0),
							"alpha": randf_range(0.03, 0.08),
							"warm": randf() > 0.65,
						}
					)
				)
		queue_redraw()

	func set_hustle_active(active: bool) -> void:
		_hustle_active = active

	func _process(delta: float) -> void:
		for orb in _orbs:
			var p: Vector2 = orb["pos"]
			p.y -= float(orb["speed"]) * delta
			p.x += float(orb["drift"]) * delta
			var rad: float = float(orb["radius"])
			if p.y < -rad:
				p.y = _size.y + rad
				p.x = randf() * _size.x
			elif p.x < -rad:
				p.x = _size.x + rad
			elif p.x > _size.x + rad:
				p.x = -rad
			orb["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var bands := 14
		var top_col := Color(0.11, 0.13, 0.25) if not _hustle_active else Color(0.19, 0.15, 0.22)
		var bot_col := Color(0.05, 0.07, 0.14) if not _hustle_active else Color(0.09, 0.08, 0.15)
		var band_h := _size.y / float(bands)
		for i in range(bands):
			var t := float(i) / float(bands - 1)
			draw_rect(
				Rect2(Vector2(0.0, float(i) * band_h), Vector2(_size.x, band_h + 2.0)),
				top_col.lerp(bot_col, t),
				true,
			)
		for orb in _orbs:
			var alpha := float(orb["alpha"])
			var col := (
				Color(1.0, 0.84, 0.30, alpha * (1.8 if _hustle_active else 1.0))
				if bool(orb["warm"])
				else Color(0.32, 0.68, 1.0, alpha)
			)
			draw_circle(orb["pos"], float(orb["radius"]), col)


class _SparkBurst:
	extends Node2D

	var _sparks: Array[Dictionary] = []
	var _elapsed: float = 0.0
	var _duration: float = 0.38

	func setup(color: Color, count: int) -> void:
		for _i in range(count):
			var angle := randf() * TAU
			var speed := randf_range(85.0, 210.0)
			(
				_sparks
				. append(
					{
						"pos": Vector2.ZERO,
						"vel": Vector2(cos(angle), sin(angle)) * speed,
						"size": randf_range(3.5, 7.5),
						"color": color if randf() > 0.25 else Color(1.0, 0.98, 0.92),
					}
				)
			)

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= _duration:
			queue_free()
			return
		for sp in _sparks:
			var vel: Vector2 = sp["vel"]
			vel.y += 280.0 * delta
			vel *= 0.94
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
		queue_redraw()

	func _draw() -> void:
		var t := clampf(_elapsed / _duration, 0.0, 1.0)
		var alpha := 1.0 - t
		var scale_f := 1.0 - t * 0.65
		for sp in _sparks:
			var c: Color = sp["color"]
			draw_circle(sp["pos"], float(sp["size"]) * scale_f, Color(c.r, c.g, c.b, alpha))


class _ConfettiShower:
	extends Node2D

	var _pieces: Array[Dictionary] = []
	var _elapsed: float = 0.0
	var _duration: float = 2.0

	func setup(board_origin: Vector2, board_px: float) -> void:
		var palette := [
			Color(1.0, 0.85, 0.25),
			Color(0.32, 0.95, 0.58),
			Color(0.42, 0.88, 1.0),
			Color(1.0, 0.45, 0.65),
			Color(0.75, 0.52, 1.0),
		]
		for _i in range(42):
			(
				_pieces
				. append(
					{
						"pos":
						Vector2(
							board_origin.x + randf() * board_px,
							board_origin.y + randf_range(-20.0, board_px * 0.25),
						),
						"vel": Vector2(randf_range(-90.0, 90.0), randf_range(-160.0, -40.0)),
						"size": Vector2(randf_range(6.0, 11.0), randf_range(4.0, 7.0)),
						"color": palette[randi() % palette.size()],
					}
				)
			)

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= _duration:
			queue_free()
			return
		for p in _pieces:
			var vel: Vector2 = p["vel"]
			vel.y += 320.0 * delta
			vel.x *= 0.985
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
		queue_redraw()

	func _draw() -> void:
		var alpha := clampf(1.0 - maxf(0.0, (_elapsed - 1.2) / 0.8), 0.0, 1.0)
		for p in _pieces:
			var c: Color = p["color"]
			var pos: Vector2 = p["pos"]
			var sz: Vector2 = p["size"]
			draw_rect(Rect2(pos - sz * 0.5, sz), Color(c.r, c.g, c.b, alpha), true)


class _ShockwaveRing:
	extends Node2D

	var _radius: float = 12.0
	var _alpha: float = 0.95
	var _color: Color = Color.WHITE

	func setup(max_radius: float, color: Color) -> void:
		_color = color
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_method(_set_radius, 12.0, max_radius, 0.34).set_ease(Tween.EASE_OUT)
		tw.tween_method(_set_alpha, 0.95, 0.0, 0.34).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(queue_free)

	func _set_radius(val: float) -> void:
		_radius = val
		queue_redraw()

	func _set_alpha(val: float) -> void:
		_alpha = val
		queue_redraw()

	func _draw() -> void:
		var col := Color(_color.r, _color.g, _color.b, _alpha)
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, col, 5.0)
		draw_arc(
			Vector2.ZERO, _radius * 0.72, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, _alpha * 0.55), 2.5
		)
