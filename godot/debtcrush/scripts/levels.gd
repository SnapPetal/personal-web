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
	},
	{
		"number": 2,
		"name": "APR Takedown",
		"subtitle": "Watch out for all 6 debt types!",
		"debt_goal": 7500,
		"moves": 22,
		"tile_types": 6,
		"star_2": 10500,
		"star_3": 14000,
	},
	{
		"number": 3,
		"name": "Auto Loan Blitz",
		"subtitle": "Build combos to pay off faster!",
		"debt_goal": 10500,
		"moves": 22,
		"tile_types": 6,
		"star_2": 14500,
		"star_3": 19000,
	},
	{
		"number": 4,
		"name": "Campus Freedom",
		"subtitle": "Chain power-ups for big payoffs!",
		"debt_goal": 13500,
		"moves": 24,
		"tile_types": 6,
		"star_2": 18500,
		"star_3": 24500,
	},
	{
		"number": 5,
		"name": "Budget Bomb Run",
		"subtitle": "Trigger L/T matches & Avalanches!",
		"debt_goal": 17000,
		"moves": 25,
		"tile_types": 6,
		"star_2": 23000,
		"star_3": 30000,
	},
	{
		"number": 6,
		"name": "Debt-Free Scream!",
		"subtitle": "Crush the mortgage & live free!",
		"debt_goal": 22000,
		"moves": 26,
		"tile_types": 6,
		"star_2": 29000,
		"star_3": 38000,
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
