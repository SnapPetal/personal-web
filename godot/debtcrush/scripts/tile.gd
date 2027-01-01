class_name DebtTile
extends Node2D

enum Special {
	NONE,
	SNOWBALL_H,
	SNOWBALL_V,
	BUDGET_BOMB,
	AVALANCHE,
}

const DEFAULT_TILE_VISUAL_SIZE := 58.0

var grid_pos: Vector2i = Vector2i.ZERO
var debt_type: int = 0
var special: int = Special.NONE
var is_crate: bool = false
var crate_hp: int = 0
var locked: bool = false

var _sprite: Sprite2D
var _shadow: Sprite2D
var _lock_sprite: Sprite2D
var _badge_draw: Node2D
var _visual_size: float = DEFAULT_TILE_VISUAL_SIZE
var _base_scale: Vector2 = Vector2.ONE
var _selected: bool = false
var _hinting: bool = false
var _anim_time: float = 0.0
var _active_tween: Tween


func setup(
	p_grid_pos: Vector2i,
	p_debt_type: int,
	p_special: int,
	p_texture: Texture2D,
	p_accent_color: Color,
) -> void:
	grid_pos = p_grid_pos
	debt_type = p_debt_type
	special = p_special

	_shadow = Sprite2D.new()
	_shadow.texture = p_texture
	_shadow.modulate = Color(0.03, 0.03, 0.10, 0.42)
	_shadow.position = Vector2(2.0, 4.5)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = p_texture
	add_child(_sprite)

	_badge_draw = _SpecialOverlay.new()
	_badge_draw.setup(p_special, p_accent_color, _visual_size)
	add_child(_badge_draw)

	_lock_sprite = Sprite2D.new()
	_lock_sprite.visible = false
	add_child(_lock_sprite)

	_apply_texture_scale(p_texture)


func set_cell_size(cell_size: float) -> void:
	_visual_size = maxf(24.0, cell_size - 8.0)
	if _sprite != null and _sprite.texture != null:
		_apply_texture_scale(_sprite.texture)
	if _lock_sprite != null and _lock_sprite.texture != null:
		_apply_lock_scale(_lock_sprite.texture)
	if _badge_draw != null:
		_badge_draw.set_visual_size(_visual_size)


func set_locked(val: bool, lock_tex: Texture2D = null) -> void:
	locked = val
	if _lock_sprite == null:
		return
	if lock_tex != null:
		_lock_sprite.texture = lock_tex
		_apply_lock_scale(lock_tex)
	_lock_sprite.visible = locked


func _apply_lock_scale(lock_tex: Texture2D) -> void:
	var sz := lock_tex.get_size()
	var max_dim := maxf(sz.x, sz.y)
	if max_dim > 0.0:
		var f := (_visual_size + 4.0) / max_dim
		_lock_sprite.scale = Vector2(f, f)


func set_as_crate(hp: int, crate_tex: Texture2D) -> void:
	is_crate = true
	crate_hp = hp
	debt_type = -1
	special = Special.NONE
	_sprite.texture = crate_tex
	_shadow.texture = crate_tex
	_apply_texture_scale(crate_tex)
	set_crate_hp(hp)


func set_crate_hp(hp: int) -> void:
	crate_hp = hp
	if crate_hp == 1:
		_sprite.modulate = Color(1.0, 0.80, 0.72)
		var tw := create_tween()
		tw.tween_property(self, "rotation", 0.10, 0.05)
		tw.tween_property(self, "rotation", -0.10, 0.05)
		tw.tween_property(self, "rotation", 0.0, 0.05)
	else:
		_sprite.modulate = Color.WHITE


func update_visual(p_texture: Texture2D, p_special: int, p_accent_color: Color) -> void:
	special = p_special
	_sprite.texture = p_texture
	_shadow.texture = p_texture
	_apply_texture_scale(p_texture)
	if _badge_draw != null:
		_badge_draw.setup(p_special, p_accent_color, _visual_size)
		_badge_draw.queue_redraw()


func _apply_texture_scale(tex: Texture2D) -> void:
	if tex == null:
		return
	var tex_size := tex.get_size()
	var max_dim := maxf(tex_size.x, tex_size.y)
	if max_dim > 0.0:
		var factor := _visual_size / max_dim
		_base_scale = Vector2(factor, factor)
		_sprite.scale = _base_scale
		_shadow.scale = _base_scale


func set_selected(val: bool) -> void:
	_selected = val
	if _badge_draw != null:
		_badge_draw.set_selected(val)
	if not _selected:
		_sprite.scale = _base_scale
		_sprite.rotation = 0.0


func set_hinting(val: bool) -> void:
	_hinting = val
	if not _hinting and not _selected:
		_sprite.scale = _base_scale
		_sprite.rotation = 0.0


func _process(delta: float) -> void:
	_anim_time += delta
	if _selected:
		var pulse := 1.08 + 0.07 * sin(_anim_time * 9.0)
		_sprite.scale = _base_scale * pulse
		_sprite.rotation = sin(_anim_time * 7.0) * 0.08
	elif _hinting:
		var wobble := 1.0 + 0.09 * absf(sin(_anim_time * 6.0))
		_sprite.scale = _base_scale * wobble
		_sprite.rotation = sin(_anim_time * 12.0) * 0.12
	elif special != Special.NONE:
		var glow := 1.02 + 0.04 * sin(_anim_time * 5.0)
		_sprite.scale = _base_scale * glow


func move_to(target_pos: Vector2, duration: float = 0.16) -> Tween:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "position", target_pos, duration)
	return _active_tween


func drop_to(target_pos: Vector2, duration: float) -> Tween:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "position", target_pos, duration)
	return _active_tween


func pop_and_free() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.13)
	tw.chain().tween_callback(queue_free)


class _SpecialOverlay:
	extends Node2D

	var _special_type: int = 0
	var _accent: Color = Color.WHITE
	var _visual_size: float = DEFAULT_TILE_VISUAL_SIZE
	var _selected: bool = false
	var _time: float = 0.0

	func setup(p_special: int, p_accent: Color, p_size: float = DEFAULT_TILE_VISUAL_SIZE) -> void:
		_special_type = p_special
		_accent = p_accent
		_visual_size = p_size
		queue_redraw()

	func set_visual_size(p_size: float) -> void:
		_visual_size = p_size
		queue_redraw()

	func set_selected(val: bool) -> void:
		_selected = val
		queue_redraw()

	func _process(delta: float) -> void:
		if _special_type != Special.NONE or _selected:
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var r := _visual_size * 0.48
		if _selected:
			var sel_pulse := 0.72 + 0.28 * sin(_time * 8.0)
			draw_arc(
				Vector2.ZERO, r + 2.0, 0.0, TAU, 32, Color(1.0, 0.94, 0.55, 0.9 * sel_pulse), 3.0
			)

		if _special_type == Special.SNOWBALL_H:
			var p := 0.75 + 0.25 * sin(_time * 6.0)
			draw_circle(Vector2.ZERO, r * 0.92, Color(0.35, 0.88, 1.0, 0.14 * p))
			draw_line(
				Vector2(-r * 0.86, 0), Vector2(r * 0.86, 0), Color(0.85, 0.98, 1.0, 0.92), 3.0
			)
			draw_colored_polygon(
				PackedVector2Array([Vector2(-r, 0), Vector2(-r * 0.72, -6), Vector2(-r * 0.72, 6)]),
				Color(0.85, 0.98, 1.0, 0.96),
			)
			draw_colored_polygon(
				PackedVector2Array([Vector2(r, 0), Vector2(r * 0.72, -6), Vector2(r * 0.72, 6)]),
				Color(0.85, 0.98, 1.0, 0.96),
			)
		elif _special_type == Special.SNOWBALL_V:
			var p := 0.75 + 0.25 * sin(_time * 6.0)
			draw_circle(Vector2.ZERO, r * 0.92, Color(0.35, 0.88, 1.0, 0.14 * p))
			draw_line(
				Vector2(0, -r * 0.86), Vector2(0, r * 0.86), Color(0.85, 0.98, 1.0, 0.92), 3.0
			)
			draw_colored_polygon(
				PackedVector2Array([Vector2(0, -r), Vector2(-6, -r * 0.72), Vector2(6, -r * 0.72)]),
				Color(0.85, 0.98, 1.0, 0.96),
			)
			draw_colored_polygon(
				PackedVector2Array([Vector2(0, r), Vector2(-6, r * 0.72), Vector2(6, r * 0.72)]),
				Color(0.85, 0.98, 1.0, 0.96),
			)
		elif _special_type == Special.BUDGET_BOMB:
			var p := 0.70 + 0.30 * sin(_time * 7.5)
			draw_circle(Vector2.ZERO, r * 0.95, Color(1.0, 0.62, 0.18, 0.16 * p))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.78, 0.2, 0.85 * p), 2.8)
		elif _special_type == Special.AVALANCHE:
			var p := 0.72 + 0.28 * sin(_time * 6.5)
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.88, 0.32, 0.18 * p))
			var start_a := _time * 1.8
			draw_arc(
				Vector2.ZERO,
				r + 1.0,
				start_a,
				start_a + PI * 1.35,
				28,
				Color(1.0, 0.92, 0.42, 0.92),
				3.2
			)
			draw_arc(
				Vector2.ZERO,
				r + 1.0,
				start_a + PI * 1.5,
				start_a + TAU - 0.15,
				16,
				Color(0.45, 0.95, 1.0, 0.88),
				3.0,
			)
