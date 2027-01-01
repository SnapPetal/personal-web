class_name DebtCrushCombos
extends RefCounted


static func execute_special_swap(
	board: Node2D,
	pos_a: Vector2i,
	pos_b: Vector2i,
) -> void:
	var tile_a: DebtTile = board._grid[pos_a.y][pos_a.x]
	var tile_b: DebtTile = board._grid[pos_b.y][pos_b.x]
	if tile_a == null or tile_b == null:
		return

	board._combo_count += 1
	var to_clear: Dictionary = {}
	var sa := tile_a.special
	var sb := tile_b.special
	var combo_bonus := 0
	var combo_banner := ""

	if sa == DebtTile.Special.AVALANCHE and sb == DebtTile.Special.AVALANCHE:
		tile_a.special = DebtTile.Special.NONE
		tile_b.special = DebtTile.Special.NONE
		board._sound.play_super_combo()
		board._sound.play_avalanche()
		board._shake_amount = 12.0
		combo_bonus = 1000
		combo_banner = "TOTAL WIPEOUT! +$1,000 BONUS!"
		var board_px: float = board._cell_size * float(board.GRID_SIZE)
		board._fx_layer.spawn_board_flash(board._board_origin, board_px, Color(1.0, 0.90, 0.35))
		(
			board
			. _fx_layer
			. spawn_shockwave(
				board._cell_to_world(pos_b),
				board._cell_size * 5.2,
				Color(1.0, 0.88, 0.25),
			)
		)
		board._spawn_popup(board._cell_to_world(pos_b), "TOTAL WIPEOUT!", Color(1.0, 0.88, 0.25))
		for r in range(board.GRID_SIZE):
			for c in range(board.GRID_SIZE):
				to_clear[Vector2i(c, r)] = true
	elif sa == DebtTile.Special.AVALANCHE or sb == DebtTile.Special.AVALANCHE:
		var ava_pos := pos_a if sa == DebtTile.Special.AVALANCHE else pos_b
		var ava_tile := tile_a if sa == DebtTile.Special.AVALANCHE else tile_b
		var other := tile_b if sa == DebtTile.Special.AVALANCHE else tile_a
		var other_special := other.special
		var target_type := resolve_avalanche_target_type(board, other)
		ava_tile.special = DebtTile.Special.NONE
		to_clear[ava_pos] = true
		to_clear[other.grid_pos] = true

		if other_special == DebtTile.Special.BUDGET_BOMB:
			board._sound.play_super_combo()
			board._sound.play_avalanche()
			board._shake_amount = 10.0
			combo_bonus = 750
			combo_banner = "BOMB AVALANCHE! +$750 BONUS!"
			board._spawn_popup(
				board._cell_to_world(ava_pos), "BOMB AVALANCHE!", Color(1.0, 0.65, 0.18)
			)
			await transform_type_for_combo(
				board,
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
			board._sound.play_super_combo()
			board._sound.play_avalanche()
			board._shake_amount = 9.0
			combo_bonus = 600
			combo_banner = "SNOWBALL STORM! +$600 BONUS!"
			board._spawn_popup(
				board._cell_to_world(ava_pos), "SNOWBALL STORM!", Color(0.45, 0.96, 1.0)
			)
			await transform_type_for_combo(
				board,
				ava_pos,
				target_type,
				DebtTile.Special.SNOWBALL_H,
				Color(0.50, 0.96, 1.0),
				to_clear,
				true,
			)
		else:
			board._sound.play_avalanche()
			board._shake_amount = 7.0
			combo_banner = "DEBT AVALANCHE!"
			board._spawn_popup(
				board._cell_to_world(ava_pos), "DEBT AVALANCHE!", Color(1.0, 0.86, 0.26)
			)
			var ava_world: Vector2 = board._cell_to_world(ava_pos)
			var bolt_color: Color = board.TILE_COLORS[clampi(
				target_type, 0, board.TILE_COLORS.size() - 1
			)]
			for r in range(board.GRID_SIZE):
				for c in range(board.GRID_SIZE):
					var t: DebtTile = board._grid[r][c]
					if t != null and not t.is_crate and t.debt_type == target_type:
						var target_cell := Vector2i(c, r)
						to_clear[target_cell] = true
						board._fx_layer.spawn_lightning(
							ava_world, board._cell_to_world(target_cell), bolt_color
						)
	else:
		var is_bomb_a := sa == DebtTile.Special.BUDGET_BOMB
		var is_bomb_b := sb == DebtTile.Special.BUDGET_BOMB
		tile_a.special = DebtTile.Special.NONE
		tile_b.special = DebtTile.Special.NONE
		to_clear[pos_a] = true
		to_clear[pos_b] = true
		if is_bomb_a and is_bomb_b:
			board._sound.play_super_combo()
			board._sound.play_bomb()
			board._shake_amount = 10.0
			combo_bonus = 500
			combo_banner = "MEGA BUDGET BOMB! +$500 BONUS!"
			(
				board
				. _fx_layer
				. spawn_shockwave(
					board._cell_to_world(pos_b),
					board._cell_size * 3.1,
					Color(1.0, 0.62, 0.16),
				)
			)
			board._spawn_popup(
				board._cell_to_world(pos_b), "MEGA BUDGET BOMB!", Color(1.0, 0.62, 0.16)
			)
			DebtCrushMatcher.add_square(to_clear, pos_b, 2, board.GRID_SIZE)
		elif is_bomb_a or is_bomb_b:
			board._sound.play_super_combo()
			board._sound.play_bomb()
			board._sound.play_snowball()
			board._shake_amount = 9.0
			combo_bonus = 450
			combo_banner = "SUPER CROSS BLAST! +$450 BONUS!"
			(
				board
				. _fx_layer
				. spawn_shockwave(
					board._cell_to_world(pos_b),
					board._cell_size * 2.2,
					Color(0.45, 0.95, 1.0),
				)
			)
			board._spawn_popup(
				board._cell_to_world(pos_b), "SUPER CROSS BLAST!", Color(0.45, 0.95, 1.0)
			)
			for d in range(-1, 2):
				var row_idx := pos_b.y + d
				var col_idx := pos_b.x + d
				if row_idx >= 0 and row_idx < board.GRID_SIZE:
					DebtCrushMatcher.add_row(to_clear, row_idx, board.GRID_SIZE)
					board._spawn_beam(Vector2i(pos_b.x, row_idx), true)
				if col_idx >= 0 and col_idx < board.GRID_SIZE:
					DebtCrushMatcher.add_col(to_clear, col_idx, board.GRID_SIZE)
					board._spawn_beam(Vector2i(col_idx, pos_b.y), false)
		else:
			board._sound.play_super_combo()
			board._sound.play_snowball()
			board._shake_amount = 7.0
			combo_bonus = 300
			combo_banner = "SNOWBALL CROSS! +$300 BONUS!"
			board._spawn_popup(
				board._cell_to_world(pos_b), "SNOWBALL CROSS!", Color(0.45, 0.95, 1.0)
			)
			board._spawn_beam(pos_b, true)
			board._spawn_beam(pos_b, false)
			DebtCrushMatcher.add_row(to_clear, pos_b.y, board.GRID_SIZE)
			DebtCrushMatcher.add_col(to_clear, pos_b.x, board.GRID_SIZE)

	await board._detonate_cells(to_clear, {}, combo_bonus, combo_banner)


static func resolve_avalanche_target_type(board: Node2D, other: DebtTile) -> int:
	var candidate := other.debt_type
	var count := 0
	for r in range(board.GRID_SIZE):
		for c in range(board.GRID_SIZE):
			var t: DebtTile = board._grid[r][c]
			if t != null and t != other and not t.is_crate and t.debt_type == candidate:
				count += 1
	if count > 0 and candidate >= 0 and candidate < board._active_types:
		return candidate
	var counts: Array[int] = []
	counts.resize(board._active_types)
	counts.fill(0)
	for r in range(board.GRID_SIZE):
		for c in range(board.GRID_SIZE):
			var t: DebtTile = board._grid[r][c]
			if (
				t != null
				and not t.is_crate
				and t.debt_type >= 0
				and t.debt_type < board._active_types
			):
				counts[t.debt_type] += 1
	var best_type := 0
	var best_count := -1
	for i in range(board._active_types):
		if counts[i] > best_count:
			best_count = counts[i]
			best_type = i
	return best_type


static func transform_type_for_combo(
	board: Node2D,
	ava_pos: Vector2i,
	target_type: int,
	target_special: int,
	bolt_color: Color,
	to_clear: Dictionary,
	alternate_snowball: bool = false,
) -> void:
	var ava_world: Vector2 = board._cell_to_world(ava_pos)
	var flip := false
	var transformed := 0
	for r in range(board.GRID_SIZE):
		for c in range(board.GRID_SIZE):
			var cell := Vector2i(c, r)
			var t: DebtTile = board._grid[r][c]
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
			var accent: Color = board.TILE_COLORS[clampi(
				t.debt_type, 0, board.TILE_COLORS.size() - 1
			)]
			t.update_visual(
				board._texture_for(t.debt_type, assigned_special), assigned_special, accent
			)
			board._fx_layer.spawn_lightning(ava_world, board._cell_to_world(cell), bolt_color)
			board._spawn_burst(board._cell_to_world(cell), bolt_color)
			transformed += 1
	if transformed > 0:
		board._sound.play_power_created()
		await board.get_tree().create_timer(0.28).timeout


static func expand_detonations(
	board: Node2D,
	initial_cells: Dictionary,
	spawns: Dictionary,
) -> Dictionary:
	var expanded: Dictionary = {}
	var queue: Array[Vector2i] = []
	for cell in initial_cells.keys():
		if board._in_bounds(cell):
			expanded[cell] = true
			queue.append(cell)

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var tile: DebtTile = board._grid[current.y][current.x]
		if tile == null or spawns.has(current):
			continue
		if tile.special == DebtTile.Special.SNOWBALL_H:
			board._sound.play_snowball()
			board._shake_amount = maxf(board._shake_amount, 5.0)
			board._spawn_beam(current, true)
			for c in range(board.GRID_SIZE):
				var nxt := Vector2i(c, current.y)
				if not expanded.has(nxt):
					expanded[nxt] = true
					queue.append(nxt)
		elif tile.special == DebtTile.Special.SNOWBALL_V:
			board._sound.play_snowball()
			board._shake_amount = maxf(board._shake_amount, 5.0)
			board._spawn_beam(current, false)
			for r in range(board.GRID_SIZE):
				var nxt := Vector2i(current.x, r)
				if not expanded.has(nxt):
					expanded[nxt] = true
					queue.append(nxt)
		elif tile.special == DebtTile.Special.BUDGET_BOMB:
			board._sound.play_bomb()
			board._shake_amount = maxf(board._shake_amount, 7.0)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nxt := Vector2i(current.x + dx, current.y + dy)
					if board._in_bounds(nxt) and not expanded.has(nxt):
						expanded[nxt] = true
						queue.append(nxt)
		elif tile.special == DebtTile.Special.AVALANCHE:
			board._sound.play_avalanche()
			board._shake_amount = maxf(board._shake_amount, 8.0)
			var pick_type: int = randi() % board._active_types
			for r in range(board.GRID_SIZE):
				for c in range(board.GRID_SIZE):
					var t: DebtTile = board._grid[r][c]
					var nxt := Vector2i(c, r)
					if t != null and t.debt_type == pick_type and not expanded.has(nxt):
						expanded[nxt] = true
						queue.append(nxt)

	return expanded
