class_name DebtCrushMatcher
extends RefCounted


static func find_match_groups(grid: Array, grid_size: int) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []

	for r in range(grid_size):
		var c := 0
		while c < grid_size:
			var t: DebtTile = grid[r][c]
			if t == null or t.is_crate or t.special == DebtTile.Special.AVALANCHE:
				c += 1
				continue
			var run_type := t.debt_type
			var end_c := c + 1
			while end_c < grid_size:
				var nxt: DebtTile = grid[r][end_c]
				if (
					nxt != null
					and not nxt.is_crate
					and nxt.special != DebtTile.Special.AVALANCHE
					and nxt.debt_type == run_type
				):
					end_c += 1
				else:
					break
			var length := end_c - c
			if length >= 3:
				var cells: Array[Vector2i] = []
				for x in range(c, end_c):
					cells.append(Vector2i(x, r))
				runs.append({"type": run_type, "cells": cells, "horiz": true, "len": length})
			c = end_c

	for c in range(grid_size):
		var r := 0
		while r < grid_size:
			var t: DebtTile = grid[r][c]
			if t == null or t.is_crate or t.special == DebtTile.Special.AVALANCHE:
				r += 1
				continue
			var run_type := t.debt_type
			var end_r := r + 1
			while end_r < grid_size:
				var nxt: DebtTile = grid[end_r][c]
				if (
					nxt != null
					and not nxt.is_crate
					and nxt.special != DebtTile.Special.AVALANCHE
					and nxt.debt_type == run_type
				):
					end_r += 1
				else:
					break
			var length := end_r - r
			if length >= 3:
				var cells: Array[Vector2i] = []
				for y in range(r, end_r):
					cells.append(Vector2i(c, y))
				runs.append({"type": run_type, "cells": cells, "horiz": false, "len": length})
			r = end_r

	var visited: Array[bool] = []
	visited.resize(runs.size())
	visited.fill(false)
	var groups: Array[Dictionary] = []

	for i in range(runs.size()):
		if visited[i]:
			continue
		visited[i] = true
		var stack: Array[int] = [i]
		var merged_cells: Dictionary = {}
		var max_h := 0
		var max_v := 0
		var group_type: int = int(runs[i]["type"])

		while not stack.is_empty():
			var idx: int = stack.pop_back()
			var run: Dictionary = runs[idx]
			if bool(run["horiz"]):
				max_h = maxi(max_h, int(run["len"]))
			else:
				max_v = maxi(max_v, int(run["len"]))
			for cell in run["cells"]:
				merged_cells[cell] = true
			for j in range(runs.size()):
				if visited[j] or int(runs[j]["type"]) != group_type:
					continue
				if _runs_overlap(run["cells"], runs[j]["cells"]):
					visited[j] = true
					stack.append(j)

		(
			groups
			. append(
				{
					"type": group_type,
					"cells": merged_cells.keys(),
					"max_h": max_h,
					"max_v": max_v,
				}
			)
		)

	return groups


static func _runs_overlap(a: Array, b: Array) -> bool:
	for cell in a:
		if b.has(cell):
			return true
	return false


static func add_row(dict: Dictionary, row: int, grid_size: int) -> void:
	if row < 0 or row >= grid_size:
		return
	for c in range(grid_size):
		dict[Vector2i(c, row)] = true


static func add_col(dict: Dictionary, col: int, grid_size: int) -> void:
	if col < 0 or col >= grid_size:
		return
	for r in range(grid_size):
		dict[Vector2i(col, r)] = true


static func add_square(dict: Dictionary, center: Vector2i, radius: int, grid_size: int) -> void:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := Vector2i(center.x + dx, center.y + dy)
			if cell.x >= 0 and cell.x < grid_size and cell.y >= 0 and cell.y < grid_size:
				dict[cell] = true


static func count_blockers(grid: Array, ice_grid: Array, grid_size: int) -> Dictionary:
	var ice := 0
	var locks := 0
	var crates := 0
	for r in range(grid_size):
		for c in range(grid_size):
			if r < ice_grid.size() and c < ice_grid[r].size() and int(ice_grid[r][c]) > 0:
				ice += 1
			if r < grid.size() and c < grid[r].size():
				var tile: DebtTile = grid[r][c]
				if tile != null:
					if tile.is_crate:
						crates += 1
					elif tile.locked:
						locks += 1
	return {"ice": ice, "locks": locks, "crates": crates, "total": ice + locks + crates}


static func format_objective_text(counts: Dictionary, has_blockers: bool) -> String:
	if not has_blockers:
		return ""
	if int(counts["total"]) <= 0:
		return "Blockers Cleared!"
	var parts: PackedStringArray = []
	if int(counts["ice"]) > 0:
		parts.append("Ice: %d" % int(counts["ice"]))
	if int(counts["locks"]) > 0:
		parts.append("Locks: %d" % int(counts["locks"]))
	if int(counts["crates"]) > 0:
		parts.append("Crates: %d" % int(counts["crates"]))
	return "Clear " + " | ".join(parts)


static func find_best_move(grid: Array, ice_grid: Array, grid_size: int) -> Array[Vector2i]:
	var best_move: Array[Vector2i] = []
	var best_score := -1
	for r in range(grid_size):
		for c in range(grid_size):
			var cur := Vector2i(c, r)
			for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
				var nxt: Vector2i = cur + dir
				if nxt.x >= grid_size or nxt.y >= grid_size:
					continue
				var ta: DebtTile = grid[cur.y][cur.x]
				var tb: DebtTile = grid[nxt.y][nxt.x]
				if ta == null or tb == null or ta.is_crate or tb.is_crate or ta.locked or tb.locked:
					continue
				var special_score := _score_special_swap(ta, tb)
				if special_score > 0:
					if special_score > best_score:
						best_score = special_score
						best_move = [cur, nxt]
					continue
				grid[cur.y][cur.x] = tb
				grid[nxt.y][nxt.x] = ta
				var groups := find_match_groups(grid, grid_size)
				grid[cur.y][cur.x] = ta
				grid[nxt.y][nxt.x] = tb
				if not groups.is_empty():
					var score := _score_groups(groups, grid, ice_grid, grid_size)
					if score > best_score:
						best_score = score
						best_move = [cur, nxt]
	return best_move


static func _score_groups(
	groups: Array[Dictionary],
	grid: Array,
	ice_grid: Array,
	grid_size: int,
) -> int:
	var score := 0
	for g in groups:
		var cells: Array = g["cells"]
		score += cells.size() * 2
		for cell in cells:
			var v: Vector2i = cell
			if v.y < ice_grid.size() and v.x < ice_grid[v.y].size() and int(ice_grid[v.y][v.x]) > 0:
				score += 12
			var tile: DebtTile = grid[v.y][v.x]
			if tile != null and tile.locked:
				score += 15
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var adj: Vector2i = v + d
				if adj.x >= 0 and adj.x < grid_size and adj.y >= 0 and adj.y < grid_size:
					var at: DebtTile = grid[adj.y][adj.x]
					if at != null and at.is_crate:
						score += 14
	return score


static func _score_special_swap(ta: DebtTile, tb: DebtTile) -> int:
	var sa := ta.special
	var sb := tb.special
	if sa == DebtTile.Special.AVALANCHE and sb == DebtTile.Special.AVALANCHE:
		return 120
	if sa == DebtTile.Special.AVALANCHE or sb == DebtTile.Special.AVALANCHE:
		var other := sb if sa == DebtTile.Special.AVALANCHE else sa
		if other != DebtTile.Special.NONE:
			return 110
		return 65
	if sa == DebtTile.Special.NONE or sb == DebtTile.Special.NONE:
		return 0
	if sa == DebtTile.Special.BUDGET_BOMB and sb == DebtTile.Special.BUDGET_BOMB:
		return 95
	if sa == DebtTile.Special.BUDGET_BOMB or sb == DebtTile.Special.BUDGET_BOMB:
		return 90
	return 80


static func pick_non_matching_type(
	grid: Array,
	row: int,
	col: int,
	active_types: int,
) -> int:
	var candidates: Array[int] = []
	for t in range(active_types):
		var makes_h: bool = (
			col >= 2
			and grid[row][col - 1] != null
			and grid[row][col - 2] != null
			and grid[row][col - 1].debt_type == t
			and grid[row][col - 2].debt_type == t
		)
		var makes_v: bool = (
			row >= 2
			and grid[row - 1][col] != null
			and grid[row - 2][col] != null
			and grid[row - 1][col].debt_type == t
			and grid[row - 2][col].debt_type == t
		)
		if not makes_h and not makes_v:
			candidates.append(t)
	if candidates.is_empty():
		return randi() % active_types
	return candidates[randi() % candidates.size()]
