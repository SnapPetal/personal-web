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
