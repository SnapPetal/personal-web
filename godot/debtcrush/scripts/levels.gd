class_name DebtCrushLevels
extends RefCounted

const LEVELS: Array[Dictionary] = [
	{
		"number": 1,
		"name": "Starter Snowball",
		"subtitle": "Crush your first credit cards!",
		"debt_goal": 4500,
		"moves": 20,
		"tile_types": 5,
		"star_2": 6500,
		"star_3": 9000,
		"ice": [],
		"locks": [],
		"crates": [],
	},
	{
		"number": 2,
		"name": "APR Takedown",
		"subtitle": "Match locked tiles in place to snap APR Padlocks!",
		"debt_goal": 7500,
		"moves": 22,
		"tile_types": 6,
		"star_2": 10500,
		"star_3": 14000,
		"ice": [],
		"locks": [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)],
		"crates": [],
	},
	{
		"number": 3,
		"name": "Auto Loan Blitz",
		"subtitle": "Match twice on Late Fee Ice to shatter it!",
		"debt_goal": 10500,
		"moves": 24,
		"tile_types": 6,
		"star_2": 14500,
		"star_3": 19000,
		"ice":
		[
			Vector2i(3, 2),
			Vector2i(4, 2),
			Vector2i(2, 3),
			Vector2i(5, 3),
			Vector2i(2, 4),
			Vector2i(5, 4),
			Vector2i(3, 5),
			Vector2i(4, 5),
		],
		"locks": [],
		"crates": [],
	},
	{
		"number": 4,
		"name": "Campus Freedom",
		"subtitle": "Match next to Collection Crates to smash them!",
		"debt_goal": 13500,
		"moves": 25,
		"tile_types": 6,
		"interest_per_crate": 150,
		"star_2": 18500,
		"star_3": 24500,
		"ice": [],
		"locks": [],
		"crates":
		[
			Vector2i(1, 3),
			Vector2i(2, 3),
			Vector2i(5, 3),
			Vector2i(6, 3),
			Vector2i(3, 4),
			Vector2i(4, 4),
		],
	},
	{
		"number": 5,
		"name": "Budget Bomb Run",
		"subtitle": "Crates & APR Locks guard the board!",
		"debt_goal": 17000,
		"moves": 26,
		"tile_types": 6,
		"interest_per_crate": 150,
		"star_2": 23000,
		"star_3": 30000,
		"ice": [],
		"locks": [Vector2i(2, 2), Vector2i(5, 2), Vector2i(2, 5), Vector2i(5, 5)],
		"crates": [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)],
	},
	{
		"number": 6,
		"name": "Debt-Free Scream!",
		"subtitle": "Ice, Locks & Crates — crush it all!",
		"debt_goal": 22000,
		"moves": 30,
		"tile_types": 6,
		"interest_per_crate": 150,
		"star_2": 29000,
		"star_3": 38000,
		"ice":
		[
			Vector2i(2, 1),
			Vector2i(5, 1),
			Vector2i(1, 3),
			Vector2i(6, 3),
			Vector2i(1, 4),
			Vector2i(6, 4),
			Vector2i(2, 6),
			Vector2i(5, 6),
		],
		"locks": [Vector2i(3, 2), Vector2i(4, 2), Vector2i(3, 5), Vector2i(4, 5)],
		"crates": [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)],
	},
]


static func get_level(index: int) -> Dictionary:
	var clamped := clampi(index, 0, LEVELS.size() - 1)
	return LEVELS[clamped]


static func count() -> int:
	return LEVELS.size()


static func format_dollars(amount: int) -> String:
	var sign_str := "-" if amount < 0 else ""
	var abs_val := absi(amount)
	var raw := str(abs_val)
	var parts: PackedStringArray = []
	var idx := raw.length()
	while idx > 0:
		var start := maxi(0, idx - 3)
		parts.append(raw.substr(start, idx - start))
		idx = start
	parts.reverse()
	return "%s$%s" % [sign_str, ",".join(parts)]


static func star_string(stars: int) -> String:
	return "STARS: %d / 3" % clampi(stars, 0, 3)


static func special_label(special: int) -> String:
	if special == DebtTile.Special.SNOWBALL_H or special == DebtTile.Special.SNOWBALL_V:
		return "SNOWBALL!"
	if special == DebtTile.Special.BUDGET_BOMB:
		return "BUDGET BOMB!"
	if special == DebtTile.Special.AVALANCHE:
		return "AVALANCHE!"
	return ""
