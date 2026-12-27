class_name DebtCrushFx
extends Node2D


func spawn_popup(world_pos: Vector2, text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = world_pos - Vector2(90.0, 18.0)
	lbl.size = Vector2(180.0, 32.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	lbl.add_theme_constant_override("outline_size", 4)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)


func spawn_burst(world_pos: Vector2, color: Color) -> void:
	for _i in range(6):
		var dot := ColorRect.new()
		dot.size = Vector2(8.0, 8.0)
		dot.position = world_pos - Vector2(4.0, 4.0)
		dot.color = color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
		var angle := randf() * TAU
		var dist := randf_range(24.0, 56.0)
		var target := dot.position + Vector2(cos(angle), sin(angle)) * dist
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", target, 0.28).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(dot.queue_free)


func spawn_beam(
	board_origin: Vector2,
	cell_size: float,
	grid_size: int,
	center: Vector2,
	horizontal: bool,
) -> void:
	var beam := ColorRect.new()
	beam.color = Color(0.55, 0.95, 1.0, 0.85)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		beam.position = Vector2(board_origin.x, center.y - 10.0)
		beam.size = Vector2(cell_size * float(grid_size), 20.0)
	else:
		beam.position = Vector2(center.x - 10.0, board_origin.y)
		beam.size = Vector2(20.0, cell_size * float(grid_size))
	add_child(beam)
	var tw := create_tween()
	tw.tween_property(beam, "modulate:a", 0.0, 0.24)
	tw.tween_callback(beam.queue_free)


static func create_backdrop(origin: Vector2, grid_size: int, cell_size: float) -> Node2D:
	var backdrop := _BoardBackdrop.new()
	backdrop.setup(origin, grid_size, cell_size)
	return backdrop


class _BoardBackdrop:
	extends Node2D

	var _origin: Vector2 = Vector2.ZERO
	var _grid_size: int = 8
	var _cell_size: float = 66.0

	func setup(origin: Vector2, grid_size: int, cell_size: float) -> void:
		_origin = origin
		_grid_size = grid_size
		_cell_size = cell_size
		queue_redraw()

	func _draw() -> void:
		var total := _cell_size * float(_grid_size)
		var frame_rect := Rect2(_origin - Vector2(12, 12), Vector2(total + 24, total + 24))
		draw_rect(frame_rect, Color(0.16, 0.20, 0.34, 0.95), true)
		draw_rect(frame_rect, Color(0.36, 0.48, 0.78, 0.85), false, 3.0)

		for r in range(_grid_size):
			for c in range(_grid_size):
				var cell_rect := Rect2(
					_origin + Vector2(float(c) * _cell_size, float(r) * _cell_size),
					Vector2(_cell_size, _cell_size),
				)
				var is_light := (r + c) % 2 == 0
				var col := Color(0.14, 0.17, 0.29) if is_light else Color(0.11, 0.14, 0.24)
				draw_rect(cell_rect.grow(-2.0), col, true)
