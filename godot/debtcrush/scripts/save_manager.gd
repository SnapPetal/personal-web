class_name DebtCrushSave
extends Node

signal progress_updated(signed_in: bool, status_text: String)

const LOCAL_SAVE_PATH := "user://debtcrush_save.json"
const DEFAULT_APP_ORIGIN := "https://app.thonbecker.biz"
const PROGRESS_PATH := "/api/debtcrush/progress"

var highest_unlocked_level: int = 0
var total_debt_crushed: int = 0
var level_stats: Dictionary = {}
var signed_in: bool = false
var user_label: String = ""

var _get_req: HTTPRequest
var _put_req: HTTPRequest
var _logout_req: HTTPRequest


func _ready() -> void:
	_load_local()
	_get_req = HTTPRequest.new()
	add_child(_get_req)
	_get_req.request_completed.connect(_on_get_completed)

	_put_req = HTTPRequest.new()
	add_child(_put_req)
	_put_req.request_completed.connect(_on_put_completed)

	_logout_req = HTTPRequest.new()
	_logout_req.max_redirects = 0
	add_child(_logout_req)
	_logout_req.request_completed.connect(_on_logout_completed)

	if OS.has_feature("web"):
		fetch_cloud_progress()
	else:
		progress_updated.emit(false, "Local Save")


func _api_origin() -> String:
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval("window.location.origin")
		var origin := str(raw) if raw != null else ""
		if origin.begins_with("http://localhost") or origin.begins_with("http://127.0.0.1"):
			return origin
		if origin.begins_with("https://app.thonbecker.biz"):
			return origin
	return DEFAULT_APP_ORIGIN


func fetch_cloud_progress() -> void:
	if not OS.has_feature("web"):
		return
	var url := _api_origin() + PROGRESS_PATH
	var err := _get_req.request(url)
	if err != OK:
		progress_updated.emit(false, "Sign in to sync saves")


func record_level_result(level_index: int, debt_paid: int, stars: int, won: bool) -> void:
	var key := str(level_index)
	var prev: Dictionary = level_stats.get(key, {"best_debt_paid": 0, "best_stars": 0})
	level_stats[key] = {
		"best_debt_paid": maxi(int(prev.get("best_debt_paid", 0)), debt_paid),
		"best_stars": maxi(int(prev.get("best_stars", 0)), stars),
	}
	total_debt_crushed += maxi(0, debt_paid)
	if won:
		highest_unlocked_level = maxi(
			highest_unlocked_level,
			mini(DebtCrushLevels.count() - 1, level_index + 1),
		)
	_save_local()

	if OS.has_feature("web") and signed_in:
		_push_level_result(level_index, debt_paid, stars, won)
	else:
		progress_updated.emit(signed_in, "Cloud Save On" if signed_in else "Sign in to sync saves")


func best_stars_for(level_index: int) -> int:
	var entry: Dictionary = level_stats.get(str(level_index), {})
	return int(entry.get("best_stars", 0))


func best_paid_for(level_index: int) -> int:
	var entry: Dictionary = level_stats.get(str(level_index), {})
	return int(entry.get("best_debt_paid", 0))


func open_sign_in() -> void:
	var login_url := _api_origin() + "/auth/login?redirect=/debtcrush"
	if OS.has_feature("web"):
		var js := "window.top.location.assign(%s);" % JSON.stringify(login_url)
		JavaScriptBridge.eval(js)
	else:
		OS.shell_open(login_url)


func sign_out() -> void:
	if not OS.has_feature("web"):
		signed_in = false
		user_label = ""
		progress_updated.emit(false, "Local Save")
		return
	var url := _api_origin() + "/auth/logout?redirect=/debtcrush"
	var headers := PackedStringArray(["Content-Type: application/x-www-form-urlencoded"])
	var csrf := _read_csrf_cookie()
	if not csrf.is_empty():
		headers.append("X-XSRF-TOKEN: %s" % csrf)
	var err := _logout_req.request(url, headers, HTTPClient.METHOD_POST, "")
	if err != OK:
		signed_in = false
		user_label = ""
		progress_updated.emit(false, "Sign in to sync saves")


func _on_logout_completed(
	_result: int,
	_response_code: int,
	_headers: PackedStringArray,
	_body: PackedByteArray,
) -> void:
	signed_in = false
	user_label = ""
	progress_updated.emit(false, "Signed out · Local Save")


func _push_level_result(level_index: int, debt_paid: int, stars: int, won: bool) -> void:
	var url := "%s%s/levels/%d" % [_api_origin(), PROGRESS_PATH, level_index]
	var headers := PackedStringArray(["Content-Type: application/json"])
	var csrf := _read_csrf_cookie()
	if not csrf.is_empty():
		headers.append("X-XSRF-TOKEN: %s" % csrf)
	var body := JSON.stringify({"debtPaid": debt_paid, "stars": stars, "won": won})
	_put_req.request(url, headers, HTTPClient.METHOD_PUT, body)


func _read_csrf_cookie() -> String:
	if not OS.has_feature("web"):
		return ""
	var js := (
		"(function(){var m=document.cookie.match(/(?:^|; )XSRF-TOKEN=([^;]+)/);"
		+ "return m?decodeURIComponent(m[1]):'';})()"
	)
	var val: Variant = JavaScriptBridge.eval(js)
	return str(val) if val != null else ""


func _on_get_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		signed_in = false
		progress_updated.emit(false, "Sign in to sync saves")
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	signed_in = true
	user_label = str(data.get("userId", ""))
	_merge_cloud_data(data)
	_save_local()
	progress_updated.emit(true, "Cloud Save On")


func _on_put_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_cloud_data(parsed as Dictionary)
		_save_local()
		progress_updated.emit(true, "Cloud Saved")


func _merge_cloud_data(data: Dictionary) -> void:
	highest_unlocked_level = maxi(
		highest_unlocked_level,
		int(data.get("highestUnlockedLevel", 0)),
	)
	total_debt_crushed = maxi(
		total_debt_crushed,
		int(data.get("totalDebtCrushed", 0)),
	)
	var levels: Variant = data.get("levels", [])
	if typeof(levels) == TYPE_ARRAY:
		for item in levels:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = item
			var key := str(int(entry.get("levelIndex", 0)))
			var prev: Dictionary = level_stats.get(key, {"best_debt_paid": 0, "best_stars": 0})
			level_stats[key] = {
				"best_debt_paid":
				maxi(
					int(prev.get("best_debt_paid", 0)),
					int(entry.get("bestDebtPaid", 0)),
				),
				"best_stars":
				maxi(
					int(prev.get("best_stars", 0)),
					int(entry.get("bestStars", 0)),
				),
			}


func _load_local() -> void:
	if not FileAccess.file_exists(LOCAL_SAVE_PATH):
		return
	var file := FileAccess.open(LOCAL_SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	highest_unlocked_level = int(data.get("highest_unlocked_level", 0))
	total_debt_crushed = int(data.get("total_debt_crushed", 0))
	var saved_levels: Variant = data.get("level_stats", {})
	if typeof(saved_levels) == TYPE_DICTIONARY:
		level_stats = saved_levels


func _save_local() -> void:
	var file := FileAccess.open(LOCAL_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	var payload := {
		"highest_unlocked_level": highest_unlocked_level,
		"total_debt_crushed": total_debt_crushed,
		"level_stats": level_stats,
	}
	file.store_string(JSON.stringify(payload))
	file.close()
