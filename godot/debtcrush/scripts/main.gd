extends Node2D

const GRID_SIZE := 8
const HINT_IDLE_SECONDS := 4.5
const SIDE_HUSTLE_MAX := 100
const SIDE_HUSTLE_DURATION := 3

const TILE_PATHS: Array[String] = [
	"res://assets/tiles/credit_card.png",
	"res://assets/tiles/car_loan.png",
	"res://assets/tiles/student_loan.png",
	"res://assets/tiles/medical_bill.png",
	"res://assets/tiles/mortgage.png",
	"res://assets/tiles/payday_loan.png",
]

const TILE_COLORS: Array[Color] = [
	Color(0.92, 0.24, 0.28),
	Color(0.18, 0.56, 0.98),
	Color(0.64, 0.30, 0.92),
	Color(0.16, 0.80, 0.48),
	Color(0.98, 0.72, 0.18),
	Color(0.96, 0.28, 0.64),
]

const POWER_SNOWBALL_PATH := "res://assets/tiles/power_snowball.png"
const POWER_BOMB_PATH := "res://assets/tiles/power_bomb.png"
const POWER_AVALANCHE_PATH := "res://assets/tiles/power_avalanche.png"
const BLOCKER_ICE_2_PATH := "res://assets/tiles/ice_2.png"
const BLOCKER_ICE_1_PATH := "res://assets/tiles/ice_1.png"
const BLOCKER_LOCK_PATH := "res://assets/tiles/apr_lock.png"
const BLOCKER_CRATE_PATH := "res://assets/tiles/collection_crate.png"

var _tile_textures: Array[Texture2D] = []
var _tex_snowball: Texture2D
var _tex_bomb: Texture2D
var _tex_avalanche: Texture2D
var _tex_ice_2: Texture2D
var _tex_ice_1: Texture2D
var _tex_lock: Texture2D
var _tex_crate: Texture2D

var _grid: Array = []
var _ice_grid: Array = []
var _ice_sprites: Array = []
var _level_index: int = 0
var _active_types: int = 6
var _debt_goal: int = 4500
var _debt_paid: int = 0
var _moves_left: int = 20
var _moves_taken: int = 0
var _interest_per_crate: int = 0
var _level_has_blockers: bool = false
var _star_2: int = 6500
var _star_3: int = 9000
var _combo_count: int = 0
var _busy: bool = false
var _game_over: bool = false
var _boosters_hammer: int = 1
var _boosters_moves: int = 1
var _boosters_shuffle: int = 1
var _hammer_armed: bool = false
var _hustle_charge: int = 0
var _hustle_moves_left: int = 0

var _selected_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_cell: Vector2i = Vector2i(-1, -1)
var _drag_start_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _idle_timer: float = 0.0
var _hint_cells: Array[Vector2i] = []

var _shake_amount: float = 0.0
var _cell_size: float = 66.0
var _board_origin: Vector2 = Vector2(388.0, 56.0)
var _drag_threshold: float = 22.0
var _bg_rect: Node2D
var _board_backdrop: Node2D
var _board_layer: Node2D
var _tiles_layer: Node2D
var _ice_layer: Node2D
var _fx_layer: DebtCrushFx
var _sound: DebtCrushSound
var _hud: DebtCrushHud
var _save: DebtCrushSave


func _ready() -> void:
	randomize()
	_load_textures()

	_sound = DebtCrushSound.new()
	add_child(_sound)

	_board_layer = Node2D.new()
	add_child(_board_layer)

	_ice_layer = Node2D.new()
	_board_layer.add_child(_ice_layer)

	_tiles_layer = Node2D.new()
	_board_layer.add_child(_tiles_layer)

	_fx_layer = DebtCrushFx.new()
	_board_layer.add_child(_fx_layer)

	_build_background()

	_hud = DebtCrushHud.new()
	add_child(_hud)
	_hud.setup(_tex_snowball, _tex_bomb, _tex_avalanche)
	_hud.prev_level_requested.connect(func() -> void: _start_level(_level_index - 1))
	_hud.next_level_requested.connect(func() -> void: _start_level(_level_index + 1))
	_hud.restart_requested.connect(func() -> void: _start_level(_level_index))
	_hud.hint_requested.connect(_show_hint)
	_hud.mute_toggled.connect(_on_toggle_mute)
	_hud.music_toggled.connect(_on_toggle_music)
	_hud.sign_in_requested.connect(func() -> void: _save.open_sign_in())
	_hud.sign_out_requested.connect(func() -> void: _save.sign_out())
	_hud.hammer_requested.connect(_on_booster_hammer)
	_hud.extra_moves_requested.connect(_on_booster_moves)
	_hud.shuffle_requested.connect(_on_booster_shuffle)

	_save = DebtCrushSave.new()
	_save.progress_updated.connect(_on_save_progress_updated)
	add_child(_save)

	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()
	_start_level(_save.highest_unlocked_level)


func _load_textures() -> void:
	_tile_textures.clear()
	for path in TILE_PATHS:
		_tile_textures.append(load(path) as Texture2D)
	_tex_snowball = load(POWER_SNOWBALL_PATH) as Texture2D
	_tex_bomb = load(POWER_BOMB_PATH) as Texture2D
	_tex_avalanche = load(POWER_AVALANCHE_PATH) as Texture2D
	_tex_ice_2 = load(BLOCKER_ICE_2_PATH) as Texture2D
	_tex_ice_1 = load(BLOCKER_ICE_1_PATH) as Texture2D
	_tex_lock = load(BLOCKER_LOCK_PATH) as Texture2D
	_tex_crate = load(BLOCKER_CRATE_PATH) as Texture2D


func _build_background() -> void:
	_bg_rect = DebtCrushFx.create_ambient_bg(Vector2(960.0, 640.0))
	add_child(_bg_rect)
	move_child(_bg_rect, 0)

	_board_backdrop = DebtCrushFx.create_backdrop(_board_origin, GRID_SIZE, _cell_size)
	_board_layer.add_child(_board_backdrop)
	_board_layer.move_child(_board_backdrop, 0)


func _apply_layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	if _bg_rect != null:
		_bg_rect.setup(vp)

	var layout := DebtCrushHud.compute_layout(vp, GRID_SIZE)
	_cell_size = float(layout["cell_size"])
	_board_origin = layout["board_origin"]
	_drag_threshold = maxf(16.0, _cell_size * 0.30)

	if _board_backdrop != null:
		_board_backdrop.setup(_board_origin, GRID_SIZE, _cell_size)
	if _hud != null:
		(
			_hud
			. apply_layout(
				vp,
				bool(layout["is_portrait"]),
				_board_origin,
				float(layout["board_px"]),
				float(layout["top_h"]),
				float(layout["bottom_h"]),
			)
		)
	_reposition_board()


func _reposition_board() -> void:
	if _grid.is_empty():
		return
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var cell := Vector2i(c, r)
			var tile: DebtTile = _grid[r][c]
			if tile != null:
				tile.set_cell_size(_cell_size)
				tile.position = _cell_to_world(cell)
			if r < _ice_sprites.size() and c < _ice_sprites[r].size():
				var ice_pad: Node2D = _ice_sprites[r][c]
				if ice_pad != null:
					ice_pad.position = _cell_to_world(cell)
					ice_pad.setup(int(_ice_grid[r][c]), _cell_size)


func _start_level(index: int) -> void:
	_level_index = clampi(index, 0, DebtCrushLevels.count() - 1)
	var data := DebtCrushLevels.get_level(_level_index)
	_debt_goal = int(data["debt_goal"])
	_moves_left = int(data["moves"])
	_moves_taken = 0
	_interest_per_crate = int(data.get("interest_per_crate", 0))
	_level_has_blockers = (
		not (data.get("ice", []) as Array).is_empty()
		or not (data.get("locks", []) as Array).is_empty()
		or not (data.get("crates", []) as Array).is_empty()
	)
	_active_types = int(data["tile_types"])
	_star_2 = int(data["star_2"])
	_star_3 = int(data["star_3"])
	_debt_paid = 0
	_combo_count = 0
	_busy = false
	_game_over = false
	_boosters_hammer = 1
	_boosters_moves = 1
	_boosters_shuffle = 1
	_hammer_armed = false
	_hustle_charge = 0
	_hustle_moves_left = 0
	_selected_cell = Vector2i(-1, -1)
	_dragging = false
	_idle_timer = 0.0
	_clear_hints()
	_hud.hide_overlay()
	(
		_hud
		. set_level_header(
			"Lvl %d: %s" % [int(data["number"]), String(data["name"])],
			String(data["subtitle"]),
		)
	)

	_rebuild_grid(data)
	_update_hud()
	_update_boosters_hud()


func _rebuild_grid(level_data: Dictionary) -> void:
	for child in _tiles_layer.get_children():
		child.queue_free()
	for child in _ice_layer.get_children():
		child.queue_free()

	_grid.clear()
	_ice_grid.clear()
	_ice_sprites.clear()
	for r in range(GRID_SIZE):
		var row: Array = []
		row.resize(GRID_SIZE)
		_grid.append(row)
		var ice_row: Array = []
		ice_row.resize(GRID_SIZE)
		ice_row.fill(0)
		_ice_grid.append(ice_row)
		var sp_row: Array = []
		sp_row.resize(GRID_SIZE)
		_ice_sprites.append(sp_row)

	var crate_cells: Array = level_data.get("crates", [])
	var lock_cells: Array = level_data.get("locks", [])
	var ice_cells: Array = level_data.get("ice", [])

	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var cell := Vector2i(c, r)
			var tile: DebtTile
			if crate_cells.has(cell):
				tile = _create_tile(cell, 0, DebtTile.Special.NONE)
				tile.set_as_crate(2, _tex_crate)
			else:
				var chosen := _pick_non_matching_type(r, c)
				tile = _create_tile(cell, chosen, DebtTile.Special.NONE)
				if lock_cells.has(cell):
					tile.set_locked(true, _tex_lock)
			var target := _cell_to_world(cell)
			tile.position = target + Vector2(0.0, -_cell_size * (2.0 + float(GRID_SIZE - r) * 0.35))
			tile.drop_to(target, 0.28 + float(r) * 0.025)
			_grid[r][c] = tile

	for cell in ice_cells:
		if _in_bounds(cell):
			_set_ice(cell, 2)

	if _find_valid_move().is_empty():
		_shuffle_board()


func _set_ice(cell: Vector2i, hp: int) -> void:
	_ice_grid[cell.y][cell.x] = hp
	var existing: Node2D = _ice_sprites[cell.y][cell.x]
	if hp <= 0:
		if existing != null:
			existing.queue_free()
			_ice_sprites[cell.y][cell.x] = null
		return
	if existing == null:
		existing = DebtCrushFx.create_ice_pad(hp, _cell_size)
		existing.position = _cell_to_world(cell)
		_ice_layer.add_child(existing)
		_ice_sprites[cell.y][cell.x] = existing
	else:
		existing.setup(hp, _cell_size)


func _pick_non_matching_type(row: int, col: int) -> int:
	return DebtCrushMatcher.pick_non_matching_type(_grid, row, col, _active_types)


func _create_tile(cell: Vector2i, debt_type: int, special: int) -> DebtTile:
	var tile := DebtTile.new()
	var tex := _texture_for(debt_type, special)
	var accent := TILE_COLORS[clampi(debt_type, 0, TILE_COLORS.size() - 1)]
	tile.setup(cell, debt_type, special, tex, accent)
	tile.set_cell_size(_cell_size)
	tile.position = _cell_to_world(cell)
	_tiles_layer.add_child(tile)
	return tile


func _texture_for(debt_type: int, special: int) -> Texture2D:
	if special == DebtTile.Special.SNOWBALL_H or special == DebtTile.Special.SNOWBALL_V:
		return _tex_snowball
	if special == DebtTile.Special.BUDGET_BOMB:
		return _tex_bomb
	if special == DebtTile.Special.AVALANCHE:
		return _tex_avalanche
	return _tile_textures[clampi(debt_type, 0, _tile_textures.size() - 1)]


func _cell_to_world(cell: Vector2i) -> Vector2:
	return (
		_board_origin
		+ Vector2(
			(float(cell.x) + 0.5) * _cell_size,
			(float(cell.y) + 0.5) * _cell_size,
		)
	)


func _world_to_cell(pos: Vector2) -> Vector2i:
	var local := pos - _board_origin
	var col := int(floorf(local.x / _cell_size))
	var row := int(floorf(local.y / _cell_size))
	if col < 0 or col >= GRID_SIZE or row < 0 or row >= GRID_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func _process(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 28.0)
		_board_layer.position = Vector2(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount),
		)
	else:
		_board_layer.position = Vector2.ZERO

	if not _busy and not _game_over:
		_idle_timer += delta
		if _idle_timer >= HINT_IDLE_SECONDS and _hint_cells.is_empty():
			_show_hint()


func _input(event: InputEvent) -> void:
	if (
		(event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	):
		_sound.start_music_if_ready()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _game_over:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			var cell := _world_to_cell(mb.position)
			if cell.x >= 0:
				_handle_cell_press(cell, mb.position)
		else:
			_dragging = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _board_backdrop != null:
			_board_backdrop.set_hover(_world_to_cell(mm.position), _hammer_armed)
		if _dragging:
			var delta := mm.position - _drag_start_pos
			if delta.length() >= _drag_threshold:
				_dragging = false
				var dir := Vector2i.ZERO
				if absf(delta.x) > absf(delta.y):
					dir = Vector2i(1 if delta.x > 0.0 else -1, 0)
				else:
					dir = Vector2i(0, 1 if delta.y > 0.0 else -1)
				var target := _drag_start_cell + dir
				if _in_bounds(target):
					_clear_selection()
					_attempt_swap(_drag_start_cell, target)


func _handle_cell_press(cell: Vector2i, world_pos: Vector2) -> void:
	_idle_timer = 0.0
	_clear_hints()
	if _hammer_armed:
		_hammer_armed = false
		_dragging = false
		_clear_selection()
		_update_boosters_hud()
		_use_hammer_on(cell)
		return
	_drag_start_cell = cell
	_drag_start_pos = world_pos
	_dragging = true

	if _selected_cell.x < 0:
		_select_cell(cell)
		return
	if _selected_cell == cell:
		_clear_selection()
		return
	var diff := (cell - _selected_cell).abs()
	if diff.x + diff.y == 1:
		var first := _selected_cell
		_clear_selection()
		_dragging = false
		_attempt_swap(first, cell)
	else:
		_select_cell(cell)


func _can_swap_tile(tile: DebtTile) -> bool:
	return tile != null and not tile.is_crate and not tile.locked


func _select_cell(cell: Vector2i) -> void:
	_clear_selection()
	var tile: DebtTile = _grid[cell.y][cell.x]
	if not _can_swap_tile(tile):
		_sound.play_invalid()
		return
	_selected_cell = cell
	tile.set_selected(true)


func _clear_selection() -> void:
	if _selected_cell.x >= 0 and _in_bounds(_selected_cell):
		var tile: DebtTile = _grid[_selected_cell.y][_selected_cell.x]
		if tile != null:
			tile.set_selected(false)
	_selected_cell = Vector2i(-1, -1)


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_SIZE and cell.y >= 0 and cell.y < GRID_SIZE


func _attempt_swap(a: Vector2i, b: Vector2i) -> void:
	var tile_a: DebtTile = _grid[a.y][a.x]
	var tile_b: DebtTile = _grid[b.y][b.x]
	if not _can_swap_tile(tile_a) or not _can_swap_tile(tile_b):
		_sound.play_invalid()
		return

	_busy = true
	_idle_timer = 0.0
	_clear_hints()
	_sound.play_swap()

	_swap_in_grid(a, b)
	var tw_a := tile_a.move_to(_cell_to_world(b), 0.16)
	tile_b.move_to(_cell_to_world(a), 0.16)
	await tw_a.finished

	var special_combo := _is_special_swap(tile_a, tile_b)
	var groups := _find_match_groups()

	if not special_combo and groups.is_empty():
		_sound.play_invalid()
		_swap_in_grid(a, b)
		var back_a := tile_a.move_to(_cell_to_world(a), 0.14)
		tile_b.move_to(_cell_to_world(b), 0.14)
		await back_a.finished
		_busy = false
		return

	_moves_left = maxi(0, _moves_left - 1)
	_moves_taken += 1
	_combo_count = 0
	var hustle_was_active := _hustle_moves_left > 0
	_update_hud()

	if special_combo:
		await _execute_special_swap(a, b)
		await _collapse_and_refill()

	await _resolve_cascades(a, b)
	if hustle_was_active and _hustle_moves_left > 0:
		_hustle_moves_left -= 1
		if _hustle_moves_left == 0:
			_hud.set_combo_text("Side Hustle 2x ended — build it up again!")
		_update_hud()
	_apply_interest_tick()

	if not _check_end_state():
		if _find_valid_move().is_empty():
			var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 4.0)
			_spawn_popup(center, "SHUFFLING!", Color(0.5, 0.9, 1.0))
			await get_tree().create_timer(0.35).timeout
			_shuffle_board()
	_busy = false


func _swap_in_grid(a: Vector2i, b: Vector2i) -> void:
	var tmp: DebtTile = _grid[a.y][a.x]
	_grid[a.y][a.x] = _grid[b.y][b.x]
	_grid[b.y][b.x] = tmp
	if _grid[a.y][a.x] != null:
		_grid[a.y][a.x].grid_pos = a
	if _grid[b.y][b.x] != null:
		_grid[b.y][b.x].grid_pos = b


func _is_special_swap(tile_a: DebtTile, tile_b: DebtTile) -> bool:
	if tile_a.special == DebtTile.Special.AVALANCHE or tile_b.special == DebtTile.Special.AVALANCHE:
		return true
	return tile_a.special != DebtTile.Special.NONE and tile_b.special != DebtTile.Special.NONE


func _execute_special_swap(pos_a: Vector2i, pos_b: Vector2i) -> void:
	var tile_a: DebtTile = _grid[pos_a.y][pos_a.x]
	var tile_b: DebtTile = _grid[pos_b.y][pos_b.x]
	if tile_a == null or tile_b == null:
		return

	_combo_count += 1
	var to_clear: Dictionary = {}
	var sa := tile_a.special
	var sb := tile_b.special
	var combo_bonus := 0
	var combo_banner := ""

	if sa == DebtTile.Special.AVALANCHE and sb == DebtTile.Special.AVALANCHE:
		tile_a.special = DebtTile.Special.NONE
		tile_b.special = DebtTile.Special.NONE
		_sound.play_super_combo()
		_sound.play_avalanche()
		_shake_amount = 12.0
		combo_bonus = 1000
		combo_banner = "TOTAL WIPEOUT! +$1,000 BONUS!"
		_fx_layer.spawn_board_flash(_board_origin, _cell_size * float(GRID_SIZE), Color(1.0, 0.90, 0.35))
		_fx_layer.spawn_shockwave(_cell_to_world(pos_b), _cell_size * 5.2, Color(1.0, 0.88, 0.25))
		_spawn_popup(_cell_to_world(pos_b), "TOTAL WIPEOUT!", Color(1.0, 0.88, 0.25))
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				to_clear[Vector2i(c, r)] = true
	elif sa == DebtTile.Special.AVALANCHE or sb == DebtTile.Special.AVALANCHE:
		var ava_pos := pos_a if sa == DebtTile.Special.AVALANCHE else pos_b
		var ava_tile := tile_a if sa == DebtTile.Special.AVALANCHE else tile_b
		var other := tile_b if sa == DebtTile.Special.AVALANCHE else tile_a
		var other_special := other.special
		var target_type := _resolve_avalanche_target_type(other)
		ava_tile.special = DebtTile.Special.NONE
		to_clear[ava_pos] = true
		to_clear[other.grid_pos] = true

		if other_special == DebtTile.Special.BUDGET_BOMB:
			_sound.play_super_combo()
			_sound.play_avalanche()
			_shake_amount = 10.0
			combo_bonus = 750
			combo_banner = "BOMB AVALANCHE! +$750 BONUS!"
			_spawn_popup(_cell_to_world(ava_pos), "BOMB AVALANCHE!", Color(1.0, 0.65, 0.18))
			await _transform_type_for_combo(
				ava_pos,
				target_type,
				DebtTile.Special.BUDGET_BOMB,
				Color(1.0, 0.68, 0.22),
				to_clear,
			)
		elif (
			other_special == DebtTile.Special.SNOWBALL_H
			or other_special == DebtTile.Special.SNOWBALL_V
		):
			_sound.play_super_combo()
			_sound.play_avalanche()
			_shake_amount = 9.0
			combo_bonus = 600
			combo_banner = "SNOWBALL STORM! +$600 BONUS!"
			_spawn_popup(_cell_to_world(ava_pos), "SNOWBALL STORM!", Color(0.45, 0.96, 1.0))
			await _transform_type_for_combo(
				ava_pos,
				target_type,
				DebtTile.Special.SNOWBALL_H,
				Color(0.50, 0.96, 1.0),
				to_clear,
				true,
			)
		else:
			_sound.play_avalanche()
			_shake_amount = 7.0
			combo_banner = "DEBT AVALANCHE!"
			_spawn_popup(_cell_to_world(ava_pos), "DEBT AVALANCHE!", Color(1.0, 0.86, 0.26))
			var ava_world := _cell_to_world(ava_pos)
			var bolt_color := TILE_COLORS[clampi(target_type, 0, TILE_COLORS.size() - 1)]
			for r in range(GRID_SIZE):
				for c in range(GRID_SIZE):
					var t: DebtTile = _grid[r][c]
					if t != null and not t.is_crate and t.debt_type == target_type:
						var target_cell := Vector2i(c, r)
						to_clear[target_cell] = true
						_fx_layer.spawn_lightning(ava_world, _cell_to_world(target_cell), bolt_color)
	else:
		var is_bomb_a := sa == DebtTile.Special.BUDGET_BOMB
		var is_bomb_b := sb == DebtTile.Special.BUDGET_BOMB
		tile_a.special = DebtTile.Special.NONE
		tile_b.special = DebtTile.Special.NONE
		to_clear[pos_a] = true
		to_clear[pos_b] = true
		if is_bomb_a and is_bomb_b:
			_sound.play_super_combo()
			_sound.play_bomb()
			_shake_amount = 10.0
			combo_bonus = 500
			combo_banner = "MEGA BUDGET BOMB! +$500 BONUS!"
			_fx_layer.spawn_shockwave(_cell_to_world(pos_b), _cell_size * 3.1, Color(1.0, 0.62, 0.16))
			_spawn_popup(_cell_to_world(pos_b), "MEGA BUDGET BOMB!", Color(1.0, 0.62, 0.16))
			DebtCrushMatcher.add_square(to_clear, pos_b, 2, GRID_SIZE)
		elif is_bomb_a or is_bomb_b:
			_sound.play_super_combo()
			_sound.play_bomb()
			_sound.play_snowball()
			_shake_amount = 9.0
			combo_bonus = 450
			combo_banner = "SUPER CROSS BLAST! +$450 BONUS!"
			_fx_layer.spawn_shockwave(_cell_to_world(pos_b), _cell_size * 2.2, Color(0.45, 0.95, 1.0))
			_spawn_popup(_cell_to_world(pos_b), "SUPER CROSS BLAST!", Color(0.45, 0.95, 1.0))
			for d in range(-1, 2):
				var row_idx := pos_b.y + d
				var col_idx := pos_b.x + d
				if row_idx >= 0 and row_idx < GRID_SIZE:
					DebtCrushMatcher.add_row(to_clear, row_idx, GRID_SIZE)
					_spawn_beam(Vector2i(pos_b.x, row_idx), true)
				if col_idx >= 0 and col_idx < GRID_SIZE:
					DebtCrushMatcher.add_col(to_clear, col_idx, GRID_SIZE)
					_spawn_beam(Vector2i(col_idx, pos_b.y), false)
		else:
			_sound.play_super_combo()
			_sound.play_snowball()
			_shake_amount = 7.0
			combo_bonus = 300
			combo_banner = "SNOWBALL CROSS! +$300 BONUS!"
			_spawn_popup(_cell_to_world(pos_b), "SNOWBALL CROSS!", Color(0.45, 0.95, 1.0))
			_spawn_beam(pos_b, true)
			_spawn_beam(pos_b, false)
			DebtCrushMatcher.add_row(to_clear, pos_b.y, GRID_SIZE)
			DebtCrushMatcher.add_col(to_clear, pos_b.x, GRID_SIZE)

	await _detonate_cells(to_clear, {}, combo_bonus, combo_banner)


func _resolve_avalanche_target_type(other: DebtTile) -> int:
	var candidate := other.debt_type
	var count := 0
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var t: DebtTile = _grid[r][c]
			if t != null and t != other and not t.is_crate and t.debt_type == candidate:
				count += 1
	if count > 0 and candidate >= 0 and candidate < _active_types:
		return candidate
	var counts: Array[int] = []
	counts.resize(_active_types)
	counts.fill(0)
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var t: DebtTile = _grid[r][c]
			if t != null and not t.is_crate and t.debt_type >= 0 and t.debt_type < _active_types:
				counts[t.debt_type] += 1
	var best_type := 0
	var best_count := -1
	for i in range(_active_types):
		if counts[i] > best_count:
			best_count = counts[i]
			best_type = i
	return best_type


func _transform_type_for_combo(
	ava_pos: Vector2i,
	target_type: int,
	target_special: int,
	bolt_color: Color,
	to_clear: Dictionary,
	alternate_snowball: bool = false,
) -> void:
	var ava_world := _cell_to_world(ava_pos)
	var flip := false
	var transformed := 0
	for r in range(GRID_SIZE):
		for c in range(GRID_SIZE):
			var cell := Vector2i(c, r)
			var t: DebtTile = _grid[r][c]
			if t == null or t.is_crate or t.debt_type != target_type:
				continue
			to_clear[cell] = true
			if cell == ava_pos or t.special != DebtTile.Special.NONE or t.locked:
				continue
			var assigned_special := target_special
			if alternate_snowball:
				assigned_special = (
					DebtTile.Special.SNOWBALL_H if not flip else DebtTile.Special.SNOWBALL_V
				)
				flip = not flip
			var accent := TILE_COLORS[clampi(t.debt_type, 0, TILE_COLORS.size() - 1)]
			t.update_visual(_texture_for(t.debt_type, assigned_special), assigned_special, accent)
			_fx_layer.spawn_lightning(ava_world, _cell_to_world(cell), bolt_color)
			_spawn_burst(_cell_to_world(cell), bolt_color)
			transformed += 1
	if transformed > 0:
		_sound.play_power_created()
		await get_tree().create_timer(0.28).timeout


func _resolve_cascades(swap_a: Vector2i, swap_b: Vector2i) -> void:
	var first_pass := true
	while true:
		var groups := _find_match_groups()
		if groups.is_empty():
			break
		_combo_count += 1
		_sound.play_match(_combo_count)

		var to_clear: Dictionary = {}
		var spawns: Dictionary = {}

		for group in groups:
			var cells: Array = group["cells"]
			var max_h: int = int(group["max_h"])
			var max_v: int = int(group["max_v"])
			var debt_type: int = int(group["type"])

			var created_special := DebtTile.Special.NONE
			if max_h >= 5 or max_v >= 5:
				created_special = DebtTile.Special.AVALANCHE
			elif max_h >= 3 and max_v >= 3:
				created_special = DebtTile.Special.BUDGET_BOMB
			elif max_h == 4:
				created_special = DebtTile.Special.SNOWBALL_H
			elif max_v == 4:
				created_special = DebtTile.Special.SNOWBALL_V

			if created_special != DebtTile.Special.NONE:
				var spawn_cell: Vector2i = cells[0]
				if first_pass:
					if cells.has(swap_b):
						spawn_cell = swap_b
					elif cells.has(swap_a):
						spawn_cell = swap_a
				spawns[spawn_cell] = {"type": debt_type, "special": created_special}

			for cell in cells:
				to_clear[cell] = true

		await _detonate_cells(to_clear, spawns)
		await _collapse_and_refill()
		first_pass = false


func _detonate_cells(
	initial_cells: Dictionary,
	spawns: Dictionary,
	combo_bonus: int = 0,
	combo_banner: String = "",
) -> void:
	var expanded: Dictionary = {}
	var queue: Array[Vector2i] = []
	for cell in initial_cells.keys():
		if _in_bounds(cell):
			expanded[cell] = true
			queue.append(cell)

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var tile: DebtTile = _grid[current.y][current.x]
		if tile == null or spawns.has(current):
			continue
		if tile.special == DebtTile.Special.SNOWBALL_H:
			_sound.play_snowball()
			_shake_amount = maxf(_shake_amount, 5.0)
			_spawn_beam(current, true)
			for c in range(GRID_SIZE):
				var nxt := Vector2i(c, current.y)
				if not expanded.has(nxt):
					expanded[nxt] = true
					queue.append(nxt)
		elif tile.special == DebtTile.Special.SNOWBALL_V:
			_sound.play_snowball()
			_shake_amount = maxf(_shake_amount, 5.0)
			_spawn_beam(current, false)
			for r in range(GRID_SIZE):
				var nxt := Vector2i(current.x, r)
				if not expanded.has(nxt):
					expanded[nxt] = true
					queue.append(nxt)
		elif tile.special == DebtTile.Special.BUDGET_BOMB:
			_sound.play_bomb()
			_shake_amount = maxf(_shake_amount, 7.0)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nxt := Vector2i(current.x + dx, current.y + dy)
					if _in_bounds(nxt) and not expanded.has(nxt):
						expanded[nxt] = true
						queue.append(nxt)
		elif tile.special == DebtTile.Special.AVALANCHE:
			_sound.play_avalanche()
			_shake_amount = maxf(_shake_amount, 8.0)
			var pick_type := randi() % _active_types
			for r in range(GRID_SIZE):
				for c in range(GRID_SIZE):
					var t: DebtTile = _grid[r][c]
					var nxt := Vector2i(c, r)
					if t != null and t.debt_type == pick_type and not expanded.has(nxt):
						expanded[nxt] = true
						queue.append(nxt)

	var cleared_count := 0
	var bonus_payoff := 0
	var sum_pos := Vector2.ZERO
	var hit_crates: Dictionary = {}

	for cell in initial_cells.keys():
		if not _in_bounds(cell):
			continue
		var src: DebtTile = _grid[cell.y][cell.x]
		if src == null or src.is_crate:
			continue
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var adj: Vector2i = cell + dir
			if _in_bounds(adj):
				var adj_tile: DebtTile = _grid[adj.y][adj.x]
				if adj_tile != null and adj_tile.is_crate:
					hit_crates[adj] = true

	for cell in expanded.keys():
		var tile: DebtTile = _grid[cell.y][cell.x]
		if tile == null:
			continue
		if tile.is_crate:
			hit_crates[cell] = true
			continue

		if _ice_grid[cell.y][cell.x] > 0:
			var next_ice: int = int(_ice_grid[cell.y][cell.x]) - 1
			_set_ice(cell, next_ice)
			_sound.play_ice_crack()
			_spawn_burst(_cell_to_world(cell), Color(0.55, 0.92, 1.0))
			if next_ice == 0:
				bonus_payoff += 150
				_spawn_popup(
					_cell_to_world(cell) + Vector2(0, -24),
					"ICE BROKEN!",
					Color(0.55, 0.95, 1.0),
				)

		if tile.locked:
			tile.set_locked(false)
			_sound.play_unlock()
			bonus_payoff += 200
			_spawn_burst(_cell_to_world(cell), Color(1.0, 0.84, 0.24))
			_spawn_popup(
				_cell_to_world(cell) + Vector2(0, -20),
				"UNLOCKED!",
				Color(1.0, 0.86, 0.28),
			)
			continue

		cleared_count += 1
		sum_pos += _cell_to_world(cell)
		var burst_color := TILE_COLORS[clampi(tile.debt_type, 0, TILE_COLORS.size() - 1)]
		_spawn_burst(_cell_to_world(cell), burst_color)

		if spawns.has(cell):
			var info: Dictionary = spawns[cell]
			var new_special: int = int(info["special"])
			var new_type: int = int(info["type"])
			tile.debt_type = new_type
			var accent := TILE_COLORS[clampi(new_type, 0, TILE_COLORS.size() - 1)]
			tile.update_visual(_texture_for(new_type, new_special), new_special, accent)
			_sound.play_power_created()
			_spawn_popup(
				_cell_to_world(cell) + Vector2(0, -18),
				DebtCrushLevels.special_label(new_special),
				Color(1.0, 0.90, 0.30),
			)
		else:
			_grid[cell.y][cell.x] = null
			tile.pop_and_free()

	for crate_cell in hit_crates.keys():
		var crate: DebtTile = _grid[crate_cell.y][crate_cell.x]
		if crate == null or not crate.is_crate:
			continue
		_sound.play_crate_hit()
		_spawn_burst(_cell_to_world(crate_cell), Color(0.72, 0.48, 0.24))
		if crate.crate_hp > 1:
			crate.set_crate_hp(crate.crate_hp - 1)
		else:
			_grid[crate_cell.y][crate_cell.x] = null
			crate.pop_and_free()
			bonus_payoff += 350
			_shake_amount = maxf(_shake_amount, 4.0)
			_spawn_popup(
				_cell_to_world(crate_cell),
				"CRATE SMASHED!",
				Color(1.0, 0.72, 0.28),
			)

	var total_bonus := bonus_payoff + combo_bonus
	if cleared_count > 0 or total_bonus > 0:
		var mult := 1.0 + float(maxi(0, _combo_count - 1)) * 0.5
		var payoff := int(roundf(float(cleared_count * 100) * mult)) + total_bonus
		var hustle_active := _hustle_moves_left > 0
		if hustle_active:
			payoff *= 2
		_debt_paid += payoff
		if cleared_count > 0:
			var center := sum_pos / float(cleared_count)
			var msg := "-%s!" % DebtCrushLevels.format_dollars(payoff)
			if hustle_active:
				msg = "2x " + msg
			if not combo_banner.is_empty():
				_hud.set_combo_text(combo_banner)
			elif _combo_count >= 2:
				msg = "%dx COMBO! %s" % [_combo_count, msg]
				_hud.set_combo_text("%dx CASCADE COMBO!" % _combo_count)
			else:
				_hud.set_combo_text("Crushed %d debt tiles!" % cleared_count)
			var pop_col := Color(1.0, 0.90, 0.28) if hustle_active else Color(0.35, 0.98, 0.62)
			_spawn_popup(center, msg, pop_col)
		if not hustle_active:
			_add_hustle_charge(cleared_count, combo_bonus)
		_update_hud()

	await get_tree().create_timer(0.15).timeout


func _collapse_and_refill() -> void:
	var max_wait := 0.0
	for c in range(GRID_SIZE):
		var write_row := GRID_SIZE - 1
		for r in range(GRID_SIZE - 1, -1, -1):
			var tile: DebtTile = _grid[r][c]
			if tile == null:
				continue
			if tile.is_crate or tile.locked:
				write_row = r - 1
				continue
			while write_row > r and _grid[write_row][c] != null:
				write_row -= 1
			if r != write_row:
				_grid[write_row][c] = tile
				_grid[r][c] = null
				tile.grid_pos = Vector2i(c, write_row)
				var dist := float(write_row - r)
				var dur := 0.14 + dist * 0.045
				tile.drop_to(_cell_to_world(Vector2i(c, write_row)), dur)
				max_wait = maxf(max_wait, dur)
			write_row -= 1

		var spawn_offset := 1
		for r in range(GRID_SIZE - 1, -1, -1):
			if _grid[r][c] != null:
				continue
			var new_type := randi() % _active_types
			var tile := _create_tile(Vector2i(c, r), new_type, DebtTile.Special.NONE)
			var target := _cell_to_world(Vector2i(c, r))
			tile.position = Vector2(
				target.x,
				minf(_board_origin.y - float(spawn_offset) * _cell_size, target.y - _cell_size),
			)
			var dur := 0.18 + float(spawn_offset) * 0.032
			tile.drop_to(target, dur)
			_grid[r][c] = tile
			max_wait = maxf(max_wait, dur)
			spawn_offset += 1

	if max_wait > 0.0:
		await get_tree().create_timer(max_wait + 0.04).timeout


func _find_match_groups() -> Array[Dictionary]:
	return DebtCrushMatcher.find_match_groups(_grid, GRID_SIZE)


func _find_valid_move() -> Array[Vector2i]:
	return DebtCrushMatcher.find_best_move(_grid, _ice_grid, GRID_SIZE)


func _shuffle_board() -> void:
	for _attempt in range(15):
		for r in range(GRID_SIZE):
			for c in range(GRID_SIZE):
				var tile: DebtTile = _grid[r][c]
				if _can_swap_tile(tile) and tile.special == DebtTile.Special.NONE:
					var new_type := _pick_non_matching_type(r, c)
					tile.debt_type = new_type
					(
						tile
						. update_visual(
							_texture_for(new_type, DebtTile.Special.NONE),
							DebtTile.Special.NONE,
							TILE_COLORS[new_type],
						)
					)
		if not _find_valid_move().is_empty():
			return


func _show_hint() -> void:
	if _busy or _game_over:
		return
	_clear_hints()
	var move := _find_valid_move()
	if move.size() == 2:
		_hint_cells = move
		for cell in _hint_cells:
			var tile: DebtTile = _grid[cell.y][cell.x]
			if tile != null:
				tile.set_hinting(true)


func _clear_hints() -> void:
	for cell in _hint_cells:
		if _in_bounds(cell):
			var tile: DebtTile = _grid[cell.y][cell.x]
			if tile != null:
				tile.set_hinting(false)
	_hint_cells.clear()


func _apply_interest_tick() -> void:
	if _interest_per_crate <= 0 or _moves_taken <= 0 or _moves_taken % 5 != 0:
		return
	var counts := DebtCrushMatcher.count_blockers(_grid, _ice_grid, GRID_SIZE)
	var crate_count := int(counts["crates"])
	if crate_count <= 0:
		return
	var interest := mini(crate_count * _interest_per_crate, 600)
	_debt_goal += interest
	var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 2.0)
	_spawn_popup(
		center,
		"+%s INTEREST!" % DebtCrushLevels.format_dollars(interest),
		Color(1.0, 0.56, 0.24),
	)
	_update_hud()


func _check_end_state() -> bool:
	var counts := DebtCrushMatcher.count_blockers(_grid, _ice_grid, GRID_SIZE)
	var blockers_left := int(counts["total"])
	if _debt_paid >= _debt_goal and blockers_left == 0:
		_game_over = true
		var move_bonus := _moves_left * 250
		_debt_paid += move_bonus
		_update_hud()
		_sound.play_win()
		_fx_layer.spawn_confetti(_board_origin, _cell_size * float(GRID_SIZE))
		var stars := _earned_stars()
		_save.record_level_result(_level_index, _debt_paid, stars, true)
		var has_next := _level_index + 1 < DebtCrushLevels.count()
		_hud.show_overlay(
			"DEBT CRUSHED!",
			DebtCrushLevels.star_string(stars),
			(
				"All goals cleared! Unused moves bonus: +%s\nTotal Debt Crushed: %s"
				% [
					DebtCrushLevels.format_dollars(move_bonus),
					DebtCrushLevels.format_dollars(_debt_paid),
				]
			),
			"Next Level" if has_next else "Play Again",
			func() -> void: _start_level(_level_index + 1 if has_next else 0),
		)
		return true

	if _debt_paid >= _debt_goal and blockers_left > 0:
		_hud.set_combo_text("Payoff hit! Clear %d remaining blockers!" % blockers_left)

	if _moves_left <= 0:
		_game_over = true
		_sound.play_lose()
		_save.record_level_result(_level_index, _debt_paid, 0, false)
		var remaining := maxi(0, _debt_goal - _debt_paid)
		var msg := (
			"Only %s left to crush! Give it another shot."
			% DebtCrushLevels.format_dollars(remaining)
		)
		if remaining == 0 and blockers_left > 0:
			msg = "Debt paid, but %d blockers remained! Try again." % blockers_left
		elif remaining > 0 and blockers_left > 0:
			msg = (
				"%s and %d blockers left! Give it another shot."
				% [DebtCrushLevels.format_dollars(remaining), blockers_left]
			)
		_hud.show_overlay(
			"OUT OF MOVES",
			DebtCrushLevels.star_string(0),
			msg,
			"Try Again",
			func() -> void: _start_level(_level_index),
		)
		return true

	return false


func _earned_stars() -> int:
	if _debt_paid >= _star_3:
		return 3
	if _debt_paid >= _star_2:
		return 2
	if _debt_paid >= _debt_goal:
		return 1
	return 0


func _add_hustle_charge(cleared_count: int, combo_bonus: int) -> void:
	if _hustle_moves_left > 0:
		return
	var gain := cleared_count * 4
	if _combo_count >= 2:
		gain += (_combo_count - 1) * 14
	if combo_bonus >= 300:
		gain += 25
	if gain <= 0:
		return
	_hustle_charge = mini(SIDE_HUSTLE_MAX, _hustle_charge + gain)
	if _hustle_charge >= SIDE_HUSTLE_MAX:
		_hustle_charge = 0
		_hustle_moves_left = SIDE_HUSTLE_DURATION
		_sound.play_hustle_activate()
		var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 4.0)
		_fx_layer.spawn_board_flash(_board_origin, _cell_size * float(GRID_SIZE), Color(1.0, 0.88, 0.25))
		_fx_layer.spawn_shockwave(center, _cell_size * 3.5, Color(1.0, 0.86, 0.24))
		_spawn_popup(center, "SIDE HUSTLE 2x PAYOFF!", Color(1.0, 0.90, 0.28))
		_hud.set_combo_text("SIDE HUSTLE ACTIVE! 2x PAYOFF FOR %d MOVES!" % SIDE_HUSTLE_DURATION)


func _update_hud() -> void:
	var counts := DebtCrushMatcher.count_blockers(_grid, _ice_grid, GRID_SIZE)
	var obj_text := DebtCrushMatcher.format_objective_text(counts, _level_has_blockers)
	_hud.set_objective_text(obj_text, int(counts["total"]) == 0)
	_hud.update_stats(
		_debt_goal, _debt_paid, _moves_left, DebtCrushLevels.star_string(_earned_stars())
	)
	_hud.update_hustle(_hustle_charge, SIDE_HUSTLE_MAX, _hustle_moves_left, SIDE_HUSTLE_DURATION)
	var hustle_on := _hustle_moves_left > 0
	if _board_backdrop != null:
		_board_backdrop.set_hustle_active(hustle_on)
	if _bg_rect != null:
		_bg_rect.set_hustle_active(hustle_on)


func _spawn_popup(world_pos: Vector2, text: String, color: Color) -> void:
	_fx_layer.spawn_popup(world_pos, text, color)


func _spawn_burst(world_pos: Vector2, color: Color) -> void:
	_fx_layer.spawn_burst(world_pos, color)


func _spawn_beam(cell: Vector2i, horizontal: bool) -> void:
	_fx_layer.spawn_beam(_board_origin, _cell_size, GRID_SIZE, _cell_to_world(cell), horizontal)


func _on_toggle_mute() -> void:
	_sound.muted = not _sound.muted
	_hud.set_muted_label(_sound.muted)


func _on_toggle_music() -> void:
	_sound.set_music_muted(not _sound.music_muted)
	_hud.set_music_label(_sound.music_muted)


func _update_boosters_hud() -> void:
	_hud.update_boosters(
		_boosters_hammer,
		_boosters_moves,
		_boosters_shuffle,
		_hammer_armed,
	)


func _on_booster_hammer() -> void:
	if _busy or _game_over:
		return
	if _hammer_armed:
		_hammer_armed = false
		_hud.set_combo_text("Hammer canceled.")
		_update_boosters_hud()
		return
	if _boosters_hammer <= 0:
		_sound.play_invalid()
		return
	_clear_selection()
	_clear_hints()
	_hammer_armed = true
	_sound.play_swap()
	_hud.set_combo_text("HAMMER ARMED: Tap any tile or blocker!")
	_update_boosters_hud()


func _use_hammer_on(cell: Vector2i) -> void:
	if _busy or _game_over or _boosters_hammer <= 0 or not _in_bounds(cell):
		return
	var tile: DebtTile = _grid[cell.y][cell.x]
	if tile == null:
		return
	_busy = true
	_boosters_hammer -= 1
	_update_boosters_hud()
	_sound.play_hammer()
	_shake_amount = 7.0
	var world := _cell_to_world(cell)
	_fx_layer.spawn_shockwave(world, _cell_size * 1.4, Color(1.0, 0.78, 0.25))
	_spawn_popup(world, "DEBT HAMMER!", Color(1.0, 0.84, 0.28))

	if tile.is_crate:
		tile.crate_hp = 1

	_combo_count = 1
	await _detonate_cells({cell: true}, {}, 100, "DEBT HAMMER SMASH!")
	await _collapse_and_refill()
	await _resolve_cascades(cell, cell)

	if not _check_end_state():
		if _find_valid_move().is_empty():
			var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 4.0)
			_spawn_popup(center, "SHUFFLING!", Color(0.5, 0.9, 1.0))
			await get_tree().create_timer(0.35).timeout
			_shuffle_board()
	_busy = false


func _on_booster_moves() -> void:
	if _busy or _game_over or _boosters_moves <= 0:
		_sound.play_invalid()
		return
	_hammer_armed = false
	_boosters_moves -= 1
	_moves_left += 5
	_sound.play_booster()
	var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 4.0)
	_fx_layer.spawn_shockwave(center, _cell_size * 2.4, Color(0.32, 0.95, 0.58))
	_spawn_popup(center, "+5 MOVES!", Color(0.32, 0.95, 0.58))
	_hud.set_combo_text("EMERGENCY FUND: +5 MOVES!")
	_update_hud()
	_update_boosters_hud()


func _on_booster_shuffle() -> void:
	if _busy or _game_over or _boosters_shuffle <= 0:
		_sound.play_invalid()
		return
	_hammer_armed = false
	_clear_selection()
	_clear_hints()
	_busy = true
	_boosters_shuffle -= 1
	_update_boosters_hud()
	_sound.play_booster()
	var center := _board_origin + Vector2(_cell_size * 4.0, _cell_size * 4.0)
	_fx_layer.spawn_board_flash(_board_origin, _cell_size * float(GRID_SIZE), Color(0.45, 0.88, 1.0))
	_spawn_popup(center, "REFINANCED!", Color(0.48, 0.92, 1.0))
	_hud.set_combo_text("REFINANCED: BOARD SHUFFLED!")
	_shuffle_board()
	await get_tree().create_timer(0.22).timeout
	_busy = false


func _on_save_progress_updated(is_signed_in: bool, status_text: String) -> void:
	_hud.set_save_status(is_signed_in, status_text)
	var best := _save.best_stars_for(_level_index)
	if best > 0 and _debt_paid == 0:
		_hud.set_combo_text("Best on this level: %s" % DebtCrushLevels.star_string(best))
