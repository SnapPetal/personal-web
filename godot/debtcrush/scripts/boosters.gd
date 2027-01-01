class_name DebtCrushBoosters
extends RefCounted


static func use_hammer_on(board: Node2D, cell: Vector2i) -> void:
	if board._busy or board._game_over or board._boosters_hammer <= 0 or not board._in_bounds(cell):
		return
	var tile: DebtTile = board._grid[cell.y][cell.x]
	if tile == null:
		return
	board._busy = true
	board._boosters_hammer -= 1
	board._update_boosters_hud()
	board._sound.play_hammer()
	board._shake_amount = 7.0
	var world: Vector2 = board._cell_to_world(cell)
	board._fx_layer.spawn_shockwave(world, board._cell_size * 1.4, Color(1.0, 0.78, 0.25))
	board._spawn_popup(world, "DEBT HAMMER!", Color(1.0, 0.84, 0.28))

	if tile.is_crate:
		tile.crate_hp = 1

	board._combo_count = 1
	await board._detonate_cells({cell: true}, {}, 100, "DEBT HAMMER SMASH!")
	await board._collapse_and_refill()
	await board._resolve_cascades(cell, cell)

	if not board._check_end_state():
		if board._find_valid_move().is_empty():
			var center: Vector2 = (
				board._board_origin + Vector2(board._cell_size * 4.0, board._cell_size * 4.0)
			)
			board._spawn_popup(center, "SHUFFLING!", Color(0.5, 0.9, 1.0))
			await board.get_tree().create_timer(0.35).timeout
			board._shuffle_board()
	board._busy = false


static func use_extra_moves(board: Node2D) -> void:
	if board._busy or board._game_over or board._boosters_moves <= 0:
		board._sound.play_invalid()
		return
	board._hammer_armed = false
	board._boosters_moves -= 1
	board._moves_left += 5
	board._sound.play_booster()
	var center: Vector2 = (
		board._board_origin + Vector2(board._cell_size * 4.0, board._cell_size * 4.0)
	)
	board._fx_layer.spawn_shockwave(center, board._cell_size * 2.4, Color(0.32, 0.95, 0.58))
	board._spawn_popup(center, "+5 MOVES!", Color(0.32, 0.95, 0.58))
	board._hud.set_combo_text("EMERGENCY FUND: +5 MOVES!")
	board._update_hud()
	board._update_boosters_hud()


static func use_shuffle(board: Node2D) -> void:
	if board._busy or board._game_over or board._boosters_shuffle <= 0:
		board._sound.play_invalid()
		return
	board._hammer_armed = false
	board._clear_selection()
	board._clear_hints()
	board._busy = true
	board._boosters_shuffle -= 1
	board._update_boosters_hud()
	board._sound.play_booster()
	var center: Vector2 = (
		board._board_origin + Vector2(board._cell_size * 4.0, board._cell_size * 4.0)
	)
	var board_px: float = board._cell_size * float(board.GRID_SIZE)
	board._fx_layer.spawn_board_flash(board._board_origin, board_px, Color(0.45, 0.88, 1.0))
	board._spawn_popup(center, "REFINANCED!", Color(0.48, 0.92, 1.0))
	board._hud.set_combo_text("REFINANCED: BOARD SHUFFLED!")
	board._shuffle_board()
	await board.get_tree().create_timer(0.22).timeout
	board._busy = false


static func toggle_hammer(board: Node2D) -> void:
	if board._busy or board._game_over:
		return
	if board._hammer_armed:
		board._hammer_armed = false
		board._hud.set_combo_text("Hammer canceled.")
		board._update_boosters_hud()
		return
	if board._boosters_hammer <= 0:
		board._sound.play_invalid()
		return
	board._clear_selection()
	board._clear_hints()
	board._hammer_armed = true
	board._sound.play_swap()
	board._hud.set_combo_text("HAMMER ARMED: Tap any tile or blocker!")
	board._update_boosters_hud()


static func add_hustle_charge(board: Node2D, cleared_count: int, combo_bonus: int) -> void:
	if board._hustle_moves_left > 0:
		return
	var gain := cleared_count * 4
	if board._combo_count >= 2:
		gain += (board._combo_count - 1) * 14
	if combo_bonus >= 300:
		gain += 25
	if gain <= 0:
		return
	board._hustle_charge = mini(board.SIDE_HUSTLE_MAX, board._hustle_charge + gain)
	if board._hustle_charge >= board.SIDE_HUSTLE_MAX:
		board._hustle_charge = 0
		board._hustle_moves_left = board.SIDE_HUSTLE_DURATION
		board._sound.play_hustle_activate()
		var center: Vector2 = (
			board._board_origin + Vector2(board._cell_size * 4.0, board._cell_size * 4.0)
		)
		var board_px: float = board._cell_size * float(board.GRID_SIZE)
		board._fx_layer.spawn_board_flash(board._board_origin, board_px, Color(1.0, 0.88, 0.25))
		board._fx_layer.spawn_shockwave(center, board._cell_size * 3.5, Color(1.0, 0.86, 0.24))
		board._spawn_popup(center, "SIDE HUSTLE 2x PAYOFF!", Color(1.0, 0.90, 0.28))
		board._hud.set_combo_text(
			"SIDE HUSTLE ACTIVE! 2x PAYOFF FOR %d MOVES!" % board.SIDE_HUSTLE_DURATION
		)
