extends Node2D

const VIEWPORT_SIZE := Vector2(960.0, 540.0)
const CHUNK_SIZE := 512.0
const GROUND_TILE_SIZE := 256.0
const TANK_HALF_SIZE := 20.0
const TANK_SPEED := 220.0
const REVERSE_SPEED_RATIO := 0.65
const HULL_TURN_SPEED := 2.8
const BULLET_SPEED := 520.0
const BULLET_MAX_RANGE := 1200.0
const RECONNECT_DELAY := 2.0
const DEBRIS_LIFETIME := 7.0
const TREAD_MARK_LIFETIME := 10.0
const TREAD_MARK_SPACING := 14.0
const MAX_TREAD_MARKS := 180
const OFFLINE_TARGET_COUNT := 6
const OFFLINE_SPAWN_MIN_DIST := 340.0
const OFFLINE_SPAWN_MAX_DIST := 760.0
const OFFLINE_DESPAWN_DIST := 1400.0

const ASSET_COLORS := ["A", "B", "C", "D"]
const BLENDER_ASSET_DIR := "res://assets/blender/"
const WORLD1_TERRAIN_TILES := [
	"terrain_w1_grass_01.png",
	"terrain_w1_grass_02.png",
	"terrain_w1_dirt_01.png",
	"terrain_w1_rocky_01.png"
]
const WRECK_DEBRIS_FILES := ["wreck_debris_01.png", "wreck_debris_02.png"]
const SHELL_NAMES := ["Light_Shell", "Medium_Shell", "Heavy_Shell", "Sniper_Shell"]
const EXPLOSION_NAMES := [
	"Explosion_A",
	"Explosion_B",
	"Explosion_C",
	"Explosion_D",
	"Explosion_E",
	"Explosion_F",
	"Explosion_G",
	"Explosion_H"
]
const TANK_LOADOUT_IDS := [
	"scout", "striker", "raider", "siege", "sentinel", "hunter", "juggernaut", "artillery"
]
const TANK_LOADOUT_NAMES := [
	"SCOUT", "STRIKER", "RAIDER", "SIEGE", "SENTINEL", "HUNTER", "JUGGERNAUT", "ARTILLERY"
]

var asset_cache: Dictionary = {}

var player_position := Vector2(256.0, 256.0)
var camera_position := Vector2(256.0, 256.0)
var player_hull_angle := -PI / 2.0
var player_turret_angle := -PI / 2.0
var left_track_phase := 0.0
var right_track_phase := 0.0
var last_tread_stamp_pos := Vector2(256.0, 256.0)
var tread_marks: Array[Dictionary] = []
var engine_load := 0.0
var sfx: TankSfx
var bullets: Array[Dictionary] = []
var targets: Array[Dictionary] = []
var score := 0
var websocket := WebSocketPeer.new()
var websocket_status := "Connecting to Spring WebSocket..."
var server_connected := false
var queue_sent := false
var local_tank_id := ""
var current_game_id := ""
var server_tanks: Dictionary = {}
var visual_tanks: Dictionary = {}
var server_projectiles: Array = []
var server_walls: Array = []
var debris: Array[Dictionary] = []
var fire_requested := false
var lobby_visible := true
var selected_tank_index := 1
var reconnect_timer := 0.0
var input_sequence := 0


func _ready() -> void:
	sfx = TankSfx.new()
	add_child(sfx)
	_ensure_offline_targets()
	_connect_to_server()
	queue_redraw()


func _process(delta: float) -> void:
	_move_player(delta)
	_update_turret_aim()
	_update_bullets(delta)
	_poll_websocket(delta)
	_interpolate_server_state(delta)
	_update_camera(delta)
	_update_tread_marks(delta)
	_update_debris(delta)
	sfx.set_engine_load(not lobby_visible, engine_load)
	_send_input()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if lobby_visible and event.is_pressed():
		if event is InputEventKey and event.keycode in [KEY_LEFT, KEY_A]:
			selected_tank_index = posmod(selected_tank_index - 1, TANK_LOADOUT_IDS.size())
			return
		if event is InputEventKey and event.keycode in [KEY_RIGHT, KEY_D]:
			selected_tank_index = posmod(selected_tank_index + 1, TANK_LOADOUT_IDS.size())
			return
		if (
			event is InputEventMouseButton
			or (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER])
		):
			if server_connected:
				_queue_for_battle()
			else:
				lobby_visible = false
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_shoot()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		fire_requested = true
		if not server_connected:
			_shoot()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		if not server_connected:
			_restart_offline()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		sfx.toggle_mute()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return camera_position + (screen_pos - VIEWPORT_SIZE / 2.0)


func _world_to_screen(world_pos: Vector2) -> Vector2:
	return world_pos - camera_position + VIEWPORT_SIZE / 2.0


func _update_camera(delta: float) -> void:
	var blend := 1.0 - exp(-delta * 10.0)
	camera_position = camera_position.lerp(player_position, blend)


func _update_turret_aim() -> void:
	if lobby_visible or server_connected:
		return
	var world_mouse := _screen_to_world(get_viewport().get_mouse_position())
	player_turret_angle = player_position.angle_to_point(world_mouse)


func _move_player(delta: float) -> void:
	if server_connected or lobby_visible:
		return
	var controls := _drive_controls()
	var turn := controls.x
	var throttle := controls.y
	engine_load = clampf(absf(throttle) + absf(turn) * 0.65, 0.0, 1.0)
	if turn != 0.0:
		player_hull_angle += turn * HULL_TURN_SPEED * delta
	var left_motion := throttle + turn * 0.75
	var right_motion := throttle - turn * 0.75
	left_track_phase += left_motion * delta * 14.0
	right_track_phase += right_motion * delta * 14.0
	if throttle == 0.0:
		return
	var speed := TANK_SPEED if throttle > 0.0 else TANK_SPEED * REVERSE_SPEED_RATIO
	var step := Vector2.RIGHT.rotated(player_hull_angle) * (throttle * speed * delta)
	var nearby_walls := _offline_walls_near(player_position, 1)

	var next_x := Vector2(player_position.x + step.x, player_position.y)
	if not _tank_hits_walls(next_x, nearby_walls):
		player_position.x = next_x.x

	var next_y := Vector2(player_position.x, player_position.y + step.y)
	if not _tank_hits_walls(next_y, nearby_walls):
		player_position.y = next_y.y

	if player_position.distance_to(last_tread_stamp_pos) >= TREAD_MARK_SPACING:
		_stamp_tread_marks(player_position, player_hull_angle)
		last_tread_stamp_pos = player_position

	_ensure_offline_targets()


func _tank_hits_walls(center: Vector2, walls: Array[Rect2]) -> bool:
	var tank_rect := Rect2(
		center - Vector2(TANK_HALF_SIZE, TANK_HALF_SIZE),
		Vector2(TANK_HALF_SIZE * 2.0, TANK_HALF_SIZE * 2.0)
	)
	for wall_rect in walls:
		if tank_rect.intersects(wall_rect):
			return true
	return false


func _shoot() -> void:
	if lobby_visible:
		return
	sfx.play_cannon()
	if server_connected:
		fire_requested = true
		return
	var muzzle := player_position + Vector2.RIGHT.rotated(player_turret_angle) * 30.0
	bullets.append(
		{
			"position": muzzle,
			"direction": Vector2.RIGHT.rotated(player_turret_angle),
			"distance": 0.0
		}
	)


func _update_bullets(delta: float) -> void:
	if server_connected:
		return
	for index in range(bullets.size() - 1, -1, -1):
		var bullet: Dictionary = bullets[index]
		var step: Vector2 = bullet["direction"] * BULLET_SPEED * delta
		bullet["position"] = bullet["position"] + step
		bullet["distance"] = float(bullet["distance"]) + step.length()
		var bullet_pos: Vector2 = bullet["position"]
		var hit := false
		for wall_rect in _offline_walls_near(bullet_pos, 1):
			if wall_rect.has_point(bullet_pos):
				sfx.play_impact()
				hit = true
				break
		if not hit:
			for target_index in range(targets.size() - 1, -1, -1):
				var target_pos: Vector2 = targets[target_index]["position"]
				if bullet_pos.distance_to(target_pos) < 26.0:
					_spawn_tank_explosion(target_pos)
					targets.remove_at(target_index)
					score += 1
					hit = true
					break
		if hit or float(bullet["distance"]) >= BULLET_MAX_RANGE:
			bullets.remove_at(index)
	_ensure_offline_targets()


func _ensure_offline_targets() -> void:
	for index in range(targets.size() - 1, -1, -1):
		var target_pos: Vector2 = targets[index]["position"]
		if target_pos.distance_to(player_position) > OFFLINE_DESPAWN_DIST:
			targets.remove_at(index)
	var attempts := 0
	while targets.size() < OFFLINE_TARGET_COUNT and attempts < 40:
		attempts += 1
		var angle := randf_range(0.0, TAU)
		var dist := randf_range(OFFLINE_SPAWN_MIN_DIST, OFFLINE_SPAWN_MAX_DIST)
		var candidate := player_position + Vector2.RIGHT.rotated(angle) * dist
		if _tank_hits_walls(candidate, _offline_walls_near(candidate, 1)):
			continue
		targets.append(
			{
				"position": candidate,
				"color": 1 + randi() % 3,
				"variant": 1 + randi() % 8
			}
		)


func _restart_offline() -> void:
	player_position = Vector2(256.0, 256.0)
	camera_position = player_position
	last_tread_stamp_pos = player_position
	player_hull_angle = -PI / 2.0
	player_turret_angle = -PI / 2.0
	bullets.clear()
	debris.clear()
	tread_marks.clear()
	targets.clear()
	score = 0
	_ensure_offline_targets()


func _connect_to_server() -> void:
	websocket = WebSocketPeer.new()
	reconnect_timer = 0.0
	var error := websocket.connect_to_url(_websocket_url())
	if error != OK:
		websocket_status = "Offline Open World · Click or Enter to deploy"


func _websocket_url() -> String:
	if not OS.has_feature("web"):
		return "ws://127.0.0.1:8080/tankgame-ws"
	var host: String = JavaScriptBridge.eval("location.host")
	var on_app_host := (
		host == "app.thonbecker.biz"
		or host.begins_with("127.0.0.1")
		or host.begins_with("localhost")
	)
	if on_app_host:
		var protocol: String = JavaScriptBridge.eval("location.protocol")
		var scheme := "wss://" if protocol == "https:" else "ws://"
		return scheme + host + "/tankgame-ws"
	return "wss://app.thonbecker.biz/tankgame-ws"


func _poll_websocket(delta: float) -> void:
	websocket.poll()
	reconnect_timer += delta
	match websocket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			reconnect_timer = 0.0
			if not server_connected:
				server_connected = true
				websocket_status = "Connected · Infinite Open World ready"
			while websocket.get_available_packet_count() > 0:
				var message := websocket.get_packet().get_string_from_utf8()
				if message.length() > 0:
					_handle_server_message(message)
		WebSocketPeer.STATE_CONNECTING:
			websocket_status = "Connecting to Spring WebSocket..."
		WebSocketPeer.STATE_CLOSED:
			if server_connected:
				server_connected = false
				queue_sent = false
				lobby_visible = true
				local_tank_id = ""
				current_game_id = ""
				visual_tanks.clear()
				debris.clear()
				websocket_status = "Connection lost · Offline mode available"
			elif reconnect_timer >= RECONNECT_DELAY:
				websocket_status = "Offline Open World · Click or Enter to explore"
				_connect_to_server()


func _queue_for_battle() -> void:
	if not server_connected or queue_sent:
		return
	websocket.send_text(
		JSON.stringify(
			{
				"action": "queue",
				"playerName": "Pilot",
				"loadoutId": TANK_LOADOUT_IDS[selected_tank_index]
			}
		)
	)
	queue_sent = true
	lobby_visible = false
	websocket_status = "Queued · Waiting for a pilot or AI opponent..."


func _send_input() -> void:
	if not server_connected or local_tank_id.is_empty():
		return
	var mouse_world := _screen_to_world(get_viewport().get_mouse_position())
	var controls := _drive_controls()
	var input := {
		"up": controls.y > 0.0,
		"down": controls.y < 0.0,
		"left": controls.x < 0.0,
		"right": controls.x > 0.0,
		"shoot":
		(
			fire_requested
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			or Input.is_action_pressed("fire")
		),
		"mouseX": mouse_world.x,
		"mouseY": mouse_world.y
	}
	websocket.send_text(
		JSON.stringify(
			{
				"action": "input",
				"gameId": current_game_id,
				"sequence": input_sequence,
				"input": input
			}
		)
	)
	input_sequence += 1
	fire_requested = false


func _drive_controls() -> Vector2:
	var left := (
		Input.is_action_pressed("move_left")
		or Input.is_key_pressed(KEY_A)
		or Input.is_key_pressed(KEY_LEFT)
	)
	var right := (
		Input.is_action_pressed("move_right")
		or Input.is_key_pressed(KEY_D)
		or Input.is_key_pressed(KEY_RIGHT)
	)
	var up := (
		Input.is_action_pressed("move_up")
		or Input.is_key_pressed(KEY_W)
		or Input.is_key_pressed(KEY_UP)
	)
	var down := (
		Input.is_action_pressed("move_down")
		or Input.is_key_pressed(KEY_S)
		or Input.is_key_pressed(KEY_DOWN)
	)
	return Vector2(float(right) - float(left), float(up) - float(down))


func _interpolate_server_state(delta: float) -> void:
	if not server_connected:
		return
	var blend := 1.0 - exp(-delta * 18.0)
	for tank_id in server_tanks:
		var target: Dictionary = server_tanks[tank_id]
		if not visual_tanks.has(tank_id):
			visual_tanks[tank_id] = target.duplicate()
			continue
		var visual: Dictionary = visual_tanks[tank_id]
		visual["x"] = lerp(float(visual.get("x", 0.0)), float(target.get("x", 0.0)), blend)
		visual["y"] = lerp(float(visual.get("y", 0.0)), float(target.get("y", 0.0)), blend)
		visual["rotation"] = lerp_angle(
			float(visual.get("rotation", 0.0)), float(target.get("rotation", 0.0)), blend
		)
		visual["hullRotation"] = lerp_angle(
			float(visual.get("hullRotation", visual.get("rotation", 0.0))),
			float(target.get("hullRotation", target.get("rotation", 0.0))),
			blend
		)
		for key in [
			"playerName", "health", "maxHealth", "color", "loadoutId", "alive", "kills", "bot"
		]:
			visual[key] = target.get(key, visual.get(key))
		visual_tanks[tank_id] = visual
	for tank_id in visual_tanks.keys():
		if not server_tanks.has(tank_id):
			visual_tanks.erase(tank_id)
	if visual_tanks.has(local_tank_id):
		var local_tank: Dictionary = visual_tanks[local_tank_id]
		var prev_pos := player_position
		player_position = Vector2(
			float(local_tank.get("x", 0.0)) + TANK_HALF_SIZE,
			float(local_tank.get("y", 0.0)) + TANK_HALF_SIZE
		)
		var controls := _drive_controls()
		engine_load = clampf(absf(controls.y) + absf(controls.x) * 0.65, 0.0, 1.0)
		left_track_phase += (controls.y + controls.x * 0.75) * delta * 14.0
		right_track_phase += (controls.y - controls.x * 0.75) * delta * 14.0
		if player_position.distance_to(prev_pos) > 0.1:
			if player_position.distance_to(last_tread_stamp_pos) >= TREAD_MARK_SPACING:
				var hull_rot := float(local_tank.get("hullRotation", player_hull_angle))
				_stamp_tread_marks(player_position, hull_rot)
				last_tread_stamp_pos = player_position


func _handle_server_message(message: String) -> void:
	var payload = JSON.parse_string(message)
	if payload == null or not payload is Dictionary:
		return
	match payload.get("type", ""):
		"connected":
			websocket_status = "Connected · Infinite Open World ready"
		"joined":
			local_tank_id = str(payload.get("tankId", ""))
			current_game_id = str(payload.get("gameId", ""))
			lobby_visible = false
			websocket_status = "Queued · Waiting for a pilot or AI opponent..."
		"state":
			var game: Dictionary = payload.get("game", {})
			current_game_id = str(game.get("gameId", current_game_id))
			var next_tanks: Dictionary = game.get("tanks", {})
			for tank_id in server_tanks:
				var previous_tank: Dictionary = server_tanks[tank_id]
				if next_tanks.has(tank_id):
					var next_tank: Dictionary = next_tanks[tank_id]
					if (
						bool(previous_tank.get("alive", true))
						and not bool(next_tank.get("alive", true))
					):
						_spawn_tank_explosion(_tank_world_position(next_tank))
			server_tanks = next_tanks
			server_projectiles = game.get("projectiles", [])
			server_walls = game.get("walls", [])
			var game_status: String = str(game.get("status", "WAITING"))
			if game_status == "FINISHED":
				lobby_visible = true
				queue_sent = false
				local_tank_id = ""
				current_game_id = ""
				visual_tanks.clear()
				websocket_status = (
					"Battle finished · Winner: " + str(game.get("winnerName", "Unknown"))
				)
			else:
				websocket_status = (
					"Open World live · %d pilots" % server_tanks.size()
					if game_status == "PLAYING"
					else "Queued · Waiting for a pilot or AI opponent..."
				)
			for tank_id in server_tanks:
				if str(tank_id) == local_tank_id:
					player_turret_angle = float(server_tanks[tank_id].get("rotation", 0.0))
					player_hull_angle = float(
						server_tanks[tank_id].get("hullRotation", player_turret_angle)
					)
		"error":
			websocket_status = "Battle error: " + str(payload.get("message", "Unknown error"))


func _tank_world_position(tank: Dictionary) -> Vector2:
	return Vector2(
		float(tank.get("x", 0.0)) + TANK_HALF_SIZE,
		float(tank.get("y", 0.0)) + TANK_HALF_SIZE
	)


func _spawn_tank_explosion(world_pos: Vector2) -> void:
	sfx.play_explosion()
	debris.append(
		{
			"position": world_pos,
			"life": 1.0,
			"max_life": 1.0,
			"size": 96.0,
			"rotation": 0.0,
			"explosion": true
		}
	)
	for index in range(9):
		debris.append(
			{
				"position": world_pos + Vector2(randf_range(-22.0, 22.0), randf_range(-16.0, 16.0)),
				"velocity": Vector2.ZERO,
				"life": DEBRIS_LIFETIME,
				"max_life": DEBRIS_LIFETIME,
				"size": randf_range(16.0, 26.0),
				"variant": index % WRECK_DEBRIS_FILES.size(),
				"rotation": randf_range(0.0, TAU),
				"spin": 0.0,
				"debris": true
			}
		)


func _stamp_tread_marks(center: Vector2, hull_angle: float) -> void:
	var right_vec := Vector2.RIGHT.rotated(hull_angle + PI / 2.0)
	for side in [-1.0, 1.0]:
		tread_marks.append(
			{
				"position": center + right_vec * (side * 19.0),
				"angle": hull_angle,
				"life": TREAD_MARK_LIFETIME
			}
		)
	while tread_marks.size() > MAX_TREAD_MARKS:
		tread_marks.remove_at(0)


func _update_tread_marks(delta: float) -> void:
	for mark in tread_marks:
		mark["life"] = float(mark["life"]) - delta
	for index in range(tread_marks.size() - 1, -1, -1):
		if float(tread_marks[index]["life"]) <= 0.0:
			tread_marks.remove_at(index)


func _draw_tread_marks() -> void:
	for mark in tread_marks:
		var alpha := clampf(float(mark["life"]) / TREAD_MARK_LIFETIME, 0.0, 1.0) * 0.42
		var screen_pos := _world_to_screen(mark["position"])
		draw_set_transform(screen_pos, float(mark["angle"]))
		draw_rect(Rect2(-5.0, -3.5, 10.0, 7.0), Color(0.08, 0.07, 0.06, alpha), true)
		draw_line(Vector2(-3.0, -3.5), Vector2(-3.0, 3.5), Color(0.03, 0.03, 0.03, alpha), 1.5)
		draw_line(Vector2(2.0, -3.5), Vector2(2.0, 3.5), Color(0.03, 0.03, 0.03, alpha), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0)


func _update_debris(delta: float) -> void:
	for piece in debris:
		piece.life = float(piece.get("life", 0.0)) - delta
	for index in range(debris.size() - 1, -1, -1):
		if float(debris[index].get("life", 0.0)) <= 0.0:
			debris.remove_at(index)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEWPORT_SIZE), Color("101827"))
	_draw_infinite_ground()
	_draw_tread_marks()
	_draw_open_world_props()

	var font := ThemeDB.fallback_font
	if server_connected:
		_draw_server_state(font)
	else:
		_draw_offline_state()

	_draw_debris()
	_draw_hud(font)

	if lobby_visible:
		_draw_lobby(font)


func _draw_infinite_ground() -> void:
	var top_left := camera_position - VIEWPORT_SIZE / 2.0
	var start_tx := int(floorf(top_left.x / GROUND_TILE_SIZE))
	var start_ty := int(floorf(top_left.y / GROUND_TILE_SIZE))
	var end_tx := int(floorf((top_left.x + VIEWPORT_SIZE.x) / GROUND_TILE_SIZE)) + 1
	var end_ty := int(floorf((top_left.y + VIEWPORT_SIZE.y) / GROUND_TILE_SIZE)) + 1
	var end_x := top_left.x + VIEWPORT_SIZE.x + GROUND_TILE_SIZE
	var end_y := top_left.y + VIEWPORT_SIZE.y + GROUND_TILE_SIZE

	for ty in range(start_ty, end_ty + 1):
		for tx in range(start_tx, end_tx + 1):
			var tile_file: String = WORLD1_TERRAIN_TILES[_world1_terrain_index(tx, ty)]
			var world_pos := Vector2(float(tx) * GROUND_TILE_SIZE, float(ty) * GROUND_TILE_SIZE)
			draw_texture_rect(
				_load_asset(BLENDER_ASSET_DIR + tile_file),
				Rect2(_world_to_screen(world_pos), Vector2(GROUND_TILE_SIZE, GROUND_TILE_SIZE)),
				false,
				Color(0.92, 0.94, 0.92, 1.0)
			)

	# Subtle tactical sector grid lines at chunk boundaries
	var grid_color := Color(0.75, 0.85, 0.90, 0.08)
	var gx := floorf(top_left.x / CHUNK_SIZE) * CHUNK_SIZE
	while gx < end_x:
		var sx := _world_to_screen(Vector2(gx, 0.0)).x
		draw_line(Vector2(sx, 0.0), Vector2(sx, VIEWPORT_SIZE.y), grid_color, 1.0)
		gx += CHUNK_SIZE
	var gy := floorf(top_left.y / CHUNK_SIZE) * CHUNK_SIZE
	while gy < end_y:
		var sy := _world_to_screen(Vector2(0.0, gy)).y
		draw_line(Vector2(0.0, sy), Vector2(VIEWPORT_SIZE.x, sy), grid_color, 1.0)
		gy += CHUNK_SIZE


func _world1_terrain_index(tx: int, ty: int) -> int:
	# Spawn clearing in chunk (0, 0) uses compacted frontier dirt
	if tx >= 0 and tx <= 1 and ty >= 0 and ty <= 1:
		return 2
	# Group tiles into 2x2 macro biome patches for cohesive frontier regions
	var bx := int(floorf(float(tx) / 2.0))
	var by := int(floorf(float(ty) / 2.0))
	var biome := _chunk_hash(bx, by, 701) % 10
	if biome < 4:
		return 0
	if biome < 7:
		return 1
	if biome < 9:
		return 2
	return 3


func _draw_open_world_props() -> void:
	var top_left := camera_position - VIEWPORT_SIZE / 2.0 - Vector2(128.0, 128.0)
	var bottom_right := camera_position + VIEWPORT_SIZE / 2.0 + Vector2(128.0, 128.0)
	var min_cx := int(floorf(top_left.x / CHUNK_SIZE))
	var max_cx := int(floorf(bottom_right.x / CHUNK_SIZE))
	var min_cy := int(floorf(top_left.y / CHUNK_SIZE))
	var max_cy := int(floorf(bottom_right.y / CHUNK_SIZE))

	for cx in range(min_cx, max_cx + 1):
		for cy in range(min_cy, max_cy + 1):
			_draw_chunk_decor(cx, cy)


func _draw_chunk_decor(cx: int, cy: int) -> void:
	var origin := Vector2(float(cx) * CHUNK_SIZE, float(cy) * CHUNK_SIZE)
	var track_pos := origin + Vector2(
		64.0 + _chunk_frac(cx, cy, 1) * (CHUNK_SIZE - 128.0),
		64.0 + _chunk_frac(cx, cy, 2) * (CHUNK_SIZE - 128.0)
	)
	var track_idx := 1 + (_chunk_hash(cx, cy, 3) & 1)
	var track_path := "res://assets/craftpix/PNG/Effects/Tire_Track_%02d.png" % track_idx
	draw_texture_rect(
		_load_asset(track_path),
		Rect2(_world_to_screen(track_pos) - Vector2(28.0, 28.0), Vector2(56.0, 56.0)),
		false,
		Color(0.15, 0.20, 0.28, 0.36)
	)
	if not (cx == 0 and cy == 0) and (_chunk_hash(cx, cy, 5) % 3) == 0:
		var crater_pos := origin + Vector2(
			96.0 + _chunk_frac(cx, cy, 6) * (CHUNK_SIZE - 192.0),
			96.0 + _chunk_frac(cx, cy, 7) * (CHUNK_SIZE - 192.0)
		)
		var crater_size := 52.0 + _chunk_frac(cx, cy, 8) * 34.0
		var crater_screen := _world_to_screen(crater_pos)
		draw_set_transform(crater_screen, _chunk_frac(cx, cy, 9) * TAU)
		draw_texture_rect(
			_load_asset(BLENDER_ASSET_DIR + "terrain_w1_crater.png"),
			Rect2(
				Vector2(-crater_size / 2.0, -crater_size / 2.0),
				Vector2(crater_size, crater_size)
			),
			false,
			Color(1.0, 1.0, 1.0, 0.82)
		)
		draw_set_transform(Vector2.ZERO, 0.0)

	var prop_files := ["pine_tree.png", "rock_outcrop.png", "supply_crate.png"]
	var prop_sizes := [54.0, 44.0, 28.0]
	var prop_count := 3 + (_chunk_hash(cx, cy, 4) % 3)
	for i in range(prop_count):
		var salt := 10 + i * 7
		var world_pos := origin + Vector2(
			40.0 + _chunk_frac(cx, cy, salt) * (CHUNK_SIZE - 80.0),
			40.0 + _chunk_frac(cx, cy, salt + 1) * (CHUNK_SIZE - 80.0)
		)
		# Keep spawn clearing center open in chunk (0, 0)
		if cx == 0 and cy == 0 and world_pos.distance_to(Vector2(256.0, 256.0)) < 140.0:
			continue
		var kind_roll := _chunk_hash(cx, cy, salt + 2) % 10
		var kind := 0 if kind_roll < 5 else (1 if kind_roll < 8 else 2)
		var size: float = prop_sizes[kind] * (0.85 + _chunk_frac(cx, cy, salt + 3) * 0.30)
		var rot := _chunk_frac(cx, cy, salt + 4) * TAU
		var screen_pos := _world_to_screen(world_pos)
		draw_circle(screen_pos + Vector2(3.0, 4.0), size * 0.36, Color(0.03, 0.05, 0.06, 0.35))
		draw_set_transform(screen_pos, rot)
		draw_texture_rect(
			_load_asset(BLENDER_ASSET_DIR + prop_files[kind]),
			Rect2(Vector2(-size / 2.0, -size / 2.0), Vector2(size, size)),
			false
		)
		draw_set_transform(Vector2.ZERO, 0.0)


func _draw_offline_state() -> void:
	for wall_rect in _offline_walls_near(camera_position, 2):
		var screen_rect := Rect2(_world_to_screen(wall_rect.position), wall_rect.size)
		_draw_wall_asset(screen_rect)
	for target in targets:
		var target_pos: Vector2 = target["position"]
		var aim_angle := target_pos.angle_to_point(player_position)
		_draw_tank_sprite(
			_world_to_screen(target_pos),
			aim_angle,
			aim_angle,
			int(target["color"]),
			int(target["variant"])
		)
	for bullet_index in range(bullets.size()):
		var bullet: Dictionary = bullets[bullet_index]
		var screen_pos := _world_to_screen(bullet["position"])
		draw_texture_rect(
			_get_shell_texture(bullet_index),
			Rect2(screen_pos - Vector2(8.0, 8.0), Vector2(16.0, 16.0)),
			false
		)
	if not lobby_visible:
		_draw_tank_sprite(
			_world_to_screen(player_position),
			player_hull_angle,
			player_turret_angle,
			0,
			selected_tank_index + 1,
			Color.WHITE,
			left_track_phase,
			right_track_phase
		)


func _draw_server_state(font: Font) -> void:
	for wall in server_walls:
		var world_pos := Vector2(float(wall.get("x", 0.0)), float(wall.get("y", 0.0)))
		var wall_size := Vector2(float(wall.get("width", 0.0)), float(wall.get("height", 0.0)))
		_draw_wall_asset(Rect2(_world_to_screen(world_pos), wall_size))
	for projectile_index in range(server_projectiles.size()):
		var projectile: Dictionary = server_projectiles[projectile_index]
		var proj_screen := _world_to_screen(
			Vector2(float(projectile.get("x", 0.0)), float(projectile.get("y", 0.0)))
		)
		draw_texture_rect(
			_get_shell_texture(projectile_index),
			Rect2(proj_screen - Vector2(8.0, 8.0), Vector2(16.0, 16.0)),
			false
		)
	for tank_id in visual_tanks:
		var tank: Dictionary = visual_tanks[tank_id]
		var tank_screen := _world_to_screen(_tank_world_position(tank))
		var is_local_tank: bool = tank_id == local_tank_id
		var tank_hash: int = abs(str(tank_id).hash())
		var loadout_index: int = _loadout_index(str(tank.get("loadoutId", "striker")))
		var turret_rot := float(tank.get("rotation", 0.0))
		var hull_rot := float(tank.get("hullRotation", turret_rot))
		var l_phase := left_track_phase if is_local_tank else 0.0
		var r_phase := right_track_phase if is_local_tank else 0.0
		_draw_tank_sprite(
			tank_screen,
			hull_rot,
			turret_rot,
			0 if is_local_tank else tank_hash % ASSET_COLORS.size(),
			loadout_index + 1,
			Color("6b778a") if not bool(tank.get("alive", true)) else Color.WHITE,
			l_phase,
			r_phase
		)
		draw_string(
			font,
			tank_screen + Vector2(-24.0, -28.0),
			str(tank.get("playerName", "Pilot")),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			Color("e8eef8")
		)
		draw_string(
			font,
			tank_screen + Vector2(-20.0, 38.0),
			"%d HP" % int(tank.get("health", 0)),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			Color("95e1d3")
		)


func _draw_debris() -> void:
	for piece in debris:
		var opacity: float = clampf(
			float(piece.get("life", 0.0)) / float(piece.get("max_life", 1.0)), 0.0, 1.0
		)
		var piece_screen := _world_to_screen(piece.get("position", Vector2.ZERO))
		var piece_size: float = float(piece.get("size", 0.0))
		if bool(piece.get("explosion", false)):
			var elapsed: float = 1.0 - float(piece.get("life", 0.0))
			var frame_index: int = mini(
				int(elapsed * float(EXPLOSION_NAMES.size())), EXPLOSION_NAMES.size() - 1
			)
			var explosion_path := (
				"res://assets/craftpix/PNG/Effects/%s.png" % EXPLOSION_NAMES[frame_index]
			)
			draw_texture_rect(
				_load_asset(explosion_path),
				Rect2(
					piece_screen - Vector2(piece_size / 2.0, piece_size / 2.0),
					Vector2(piece_size, piece_size)
				),
				false,
				Color(1.0, 1.0, 1.0, opacity)
			)
			continue
		var debris_variant: int = int(piece.get("variant", 0)) % WRECK_DEBRIS_FILES.size()
		var debris_texture := _load_asset(BLENDER_ASSET_DIR + WRECK_DEBRIS_FILES[debris_variant])
		draw_set_transform(piece_screen, float(piece.get("rotation", 0.0)))
		draw_texture_rect(
			debris_texture,
			Rect2(Vector2(-piece_size / 2.0, -piece_size / 2.0), Vector2(piece_size, piece_size)),
			false,
			Color(1.0, 1.0, 1.0, opacity)
		)
		draw_set_transform(Vector2.ZERO, 0.0)


func _draw_hud(font: Font) -> void:
	draw_rect(Rect2(0.0, 0.0, VIEWPORT_SIZE.x, 62.0), Color(0.06, 0.09, 0.14, 0.78), true)
	draw_string(
		font,
		Vector2(20, 28),
		"IRONBOUND ONLINE · INFINITE OPEN WORLD",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		20,
		Color("e8eef8")
	)
	draw_string(
		font,
		Vector2(20, 50),
		"W/S drive · A/D steer · mouse turret · click/space shoot · M sfx",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color("9fb2cf")
	)
	var sector_x := int(floorf(player_position.x / CHUNK_SIZE))
	var sector_y := int(floorf(player_position.y / CHUNK_SIZE))
	draw_string(
		font,
		Vector2(540, 28),
		"Pilots: %d" % server_tanks.size() if server_connected else "Kills: %d" % score,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		18,
		Color("ffd166")
	)
	draw_string(
		font,
		Vector2(540, 50),
		"POS (%d, %d) · SECTOR (%d, %d)"
		% [int(player_position.x), int(player_position.y), sector_x, sector_y],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color("8bd5ca")
	)
	_draw_minimap()
	draw_rect(
		Rect2(0.0, VIEWPORT_SIZE.y - 28.0, VIEWPORT_SIZE.x, 28.0),
		Color(0.06, 0.09, 0.14, 0.86),
		true
	)
	var sfx_label := "SFX: MUTED" if sfx.muted else "SFX: ON"
	draw_string(
		font,
		Vector2(20, VIEWPORT_SIZE.y - 9.0),
		websocket_status + "  ·  " + sfx_label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color("8bd5ca")
	)


func _draw_minimap() -> void:
	var map_rect := Rect2(VIEWPORT_SIZE.x - 150.0, 72.0, 136.0, 102.0)
	var map_center := map_rect.position + map_rect.size / 2.0
	var radar_scale := 0.045
	draw_rect(map_rect, Color(0.05, 0.09, 0.14, 0.82), true)
	draw_rect(map_rect, Color("4b5d73"), false, 1.5)

	if server_connected:
		for wall in server_walls:
			var rel := (
				Vector2(float(wall.get("x", 0.0)), float(wall.get("y", 0.0))) - player_position
			) * radar_scale
			var sz := Vector2(
				maxf(2.0, float(wall.get("width", 0.0)) * radar_scale),
				maxf(2.0, float(wall.get("height", 0.0)) * radar_scale)
			)
			var pt := map_center + rel
			if map_rect.has_point(pt):
				draw_rect(Rect2(pt, sz), Color(0.55, 0.63, 0.72, 0.75), true)
		for tank_id in visual_tanks:
			var tank: Dictionary = visual_tanks[tank_id]
			if not bool(tank.get("alive", true)):
				continue
			var rel := (_tank_world_position(tank) - player_position) * radar_scale
			var pt := map_center + rel
			if map_rect.has_point(pt):
				var blip := Color("5eead4") if tank_id == local_tank_id else Color("ff6b6b")
				draw_circle(pt, 3.0, blip)
	else:
		for wall_rect in _offline_walls_near(player_position, 2):
			var pt := map_center + (wall_rect.position - player_position) * radar_scale
			var sz := Vector2(
				maxf(2.0, wall_rect.size.x * radar_scale),
				maxf(2.0, wall_rect.size.y * radar_scale)
			)
			if map_rect.has_point(pt):
				draw_rect(Rect2(pt, sz), Color(0.55, 0.63, 0.72, 0.75), true)
		for target in targets:
			var target_pos: Vector2 = target["position"]
			var pt := map_center + (target_pos - player_position) * radar_scale
			if map_rect.has_point(pt):
				draw_circle(pt, 3.0, Color("ff6b6b"))
		draw_circle(map_center, 3.2, Color("5eead4"))


func _draw_lobby(font: Font) -> void:
	draw_rect(Rect2(250, 165, 460, 220), Color(0.05, 0.09, 0.15, 0.96), true)
	draw_string(
		font,
		Vector2(250, 195),
		"IRONBOUND ONLINE",
		HORIZONTAL_ALIGNMENT_CENTER,
		460,
		28,
		Color("95e1d3")
	)
	draw_string(
		font,
		Vector2(250, 218),
		"INFINITE OPEN-WORLD TANK SURVIVAL",
		HORIZONTAL_ALIGNMENT_CENTER,
		460,
		15,
		Color("e8eef8")
	)
	_draw_tank_sprite(Vector2(480.0, 250.0), -PI / 2.0, -PI / 2.0, 0, selected_tank_index + 1)
	draw_string(
		font,
		Vector2(250, 285),
		TANK_LOADOUT_NAMES[selected_tank_index],
		HORIZONTAL_ALIGNMENT_CENTER,
		460,
		20,
		Color("ffd166")
	)
	draw_string(
		font,
		Vector2(250, 310),
		"A / D or arrows to choose · click or Enter to deploy",
		HORIZONTAL_ALIGNMENT_CENTER,
		460,
		14,
		Color("ffd166")
	)
	draw_string(
		font,
		Vector2(250, 335),
		"Loadout %d of %d" % [selected_tank_index + 1, TANK_LOADOUT_IDS.size()],
		HORIZONTAL_ALIGNMENT_CENTER,
		460,
		16,
		Color("9fb2cf")
	)
	var subtitle := (
		"An AI opponent joins if no pilot is found"
		if server_connected
		else "Offline infinite world ready (server reconnecting)"
	)
	draw_string(
		font, Vector2(250, 360), subtitle, HORIZONTAL_ALIGNMENT_CENTER, 460, 13, Color("9fb2cf")
	)


func _draw_wall_asset(wall_rect: Rect2) -> void:
	var shadow_rect := Rect2(wall_rect.position + Vector2(3.0, 4.0), wall_rect.size)
	draw_rect(shadow_rect, Color(0.03, 0.05, 0.07, 0.42), true)
	if wall_rect.size.x >= 50.0 and wall_rect.size.y >= 50.0:
		draw_texture_rect(
			_load_asset(BLENDER_ASSET_DIR + "bunker_block.png"), wall_rect, false
		)
		return
	var barrier_texture := _load_asset(BLENDER_ASSET_DIR + "concrete_barrier.png")
	if wall_rect.size.x >= wall_rect.size.y:
		var seg_width: float = maxf(wall_rect.size.y * 2.5, 48.0)
		var cursor_x: float = wall_rect.position.x
		var end_x: float = wall_rect.position.x + wall_rect.size.x
		while cursor_x < end_x:
			var draw_w: float = minf(seg_width, end_x - cursor_x)
			draw_texture_rect(
				barrier_texture,
				Rect2(cursor_x, wall_rect.position.y, draw_w, wall_rect.size.y),
				false
			)
			cursor_x += seg_width
	else:
		var seg_height: float = maxf(wall_rect.size.x * 2.5, 48.0)
		var cursor_y: float = wall_rect.position.y
		var end_y: float = wall_rect.position.y + wall_rect.size.y
		while cursor_y < end_y:
			var draw_h: float = minf(seg_height, end_y - cursor_y)
			var center := Vector2(
				wall_rect.position.x + wall_rect.size.x / 2.0, cursor_y + draw_h / 2.0
			)
			draw_set_transform(center, PI / 2.0)
			draw_texture_rect(
				barrier_texture,
				Rect2(-draw_h / 2.0, -wall_rect.size.x / 2.0, draw_h, wall_rect.size.x),
				false
			)
			draw_set_transform(Vector2.ZERO, 0.0)
			cursor_y += seg_height


func _offline_walls_near(world_pos: Vector2, chunk_radius: int) -> Array[Rect2]:
	var center_cx := int(floorf(world_pos.x / CHUNK_SIZE))
	var center_cy := int(floorf(world_pos.y / CHUNK_SIZE))
	var walls: Array[Rect2] = []
	for cx in range(center_cx - chunk_radius, center_cx + chunk_radius + 1):
		for cy in range(center_cy - chunk_radius, center_cy + chunk_radius + 1):
			walls.append_array(_offline_walls_for_chunk(cx, cy))
	return walls


func _offline_walls_for_chunk(cx: int, cy: int) -> Array[Rect2]:
	var ox := float(cx) * CHUNK_SIZE
	var oy := float(cy) * CHUNK_SIZE
	if cx == 0 and cy == 0:
		return [
			Rect2(ox + 48.0, oy + 48.0, 140.0, 24.0),
			Rect2(ox + CHUNK_SIZE - 188.0, oy + CHUNK_SIZE - 72.0, 140.0, 24.0)
		]
	var layout := _chunk_hash(cx, cy, 99) % 5
	var off_x := 64.0 + _chunk_frac(cx, cy, 100) * (CHUNK_SIZE - 268.0)
	var off_y := 64.0 + _chunk_frac(cx, cy, 101) * (CHUNK_SIZE - 268.0)
	match layout:
		0:
			return [Rect2(ox + off_x, oy + off_y, 96.0, 96.0)]
		1:
			return [Rect2(ox + off_x, oy + off_y, 140.0, 24.0)]
		2:
			return [Rect2(ox + off_x, oy + off_y, 24.0, 140.0)]
		3:
			return [
				Rect2(ox + 72.0, oy + 72.0, 96.0, 96.0),
				Rect2(ox + 296.0, oy + 360.0, 140.0, 24.0)
			]
		_:
			return [
				Rect2(ox + 80.0, oy + 340.0, 140.0, 24.0),
				Rect2(ox + 360.0, oy + 80.0, 24.0, 140.0)
			]


func _chunk_hash(cx: int, cy: int, salt: int) -> int:
	var h := (cx * 374761393) ^ (cy * 668265263) ^ (salt * 1442695041)
	h = (h ^ (h >> 13)) * 1274126177
	return abs(h ^ (h >> 16))


func _chunk_frac(cx: int, cy: int, salt: int) -> float:
	return float(_chunk_hash(cx, cy, salt) % 10000) / 10000.0


func _draw_tank_sprite(
	position: Vector2,
	hull_angle: float,
	turret_angle: float,
	color_index: int,
	variant_index: int,
	modulate: Color = Color.WHITE,
	left_phase: float = 0.0,
	right_phase: float = 0.0
) -> void:
	var color_code: String = ASSET_COLORS[clampi(color_index, 0, ASSET_COLORS.size() - 1)]
	var hull_path := (
		"res://assets/craftpix/PNG/Hulls_Color_%s/Hull_%02d.png" % [color_code, variant_index]
	)
	var gun_path := (
		"res://assets/craftpix/PNG/Weapon_Color_%s_256X256/Gun_%02d.png"
		% [color_code, variant_index]
	)
	var track_variant: int = 1 + (variant_index - 1) % 4
	var left_code: String = "A" if posmod(int(floorf(left_phase)), 2) == 0 else "B"
	var right_code: String = "A" if posmod(int(floorf(right_phase)), 2) == 0 else "B"
	var left_track_path := (
		"res://assets/craftpix/PNG/Tracks/Track_%d_%s.png" % [track_variant, left_code]
	)
	var right_track_path := (
		"res://assets/craftpix/PNG/Tracks/Track_%d_%s.png" % [track_variant, right_code]
	)
	draw_set_transform(position, hull_angle + PI / 2.0)
	draw_texture_rect(_load_asset(left_track_path), Rect2(-27.0, -27.0, 11.0, 54.0), false, modulate)
	draw_texture_rect(_load_asset(right_track_path), Rect2(16.0, -27.0, 11.0, 54.0), false, modulate)
	draw_texture_rect(_load_asset(hull_path), Rect2(-28.0, -28.0, 56.0, 56.0), false, modulate)
	draw_set_transform(position, turret_angle + PI / 2.0)
	draw_texture_rect(_load_asset(gun_path), Rect2(-28.0, -28.0, 56.0, 56.0), false, modulate)
	draw_set_transform(Vector2.ZERO, 0.0)


func _loadout_index(loadout_id: String) -> int:
	var index := TANK_LOADOUT_IDS.find(loadout_id.to_lower())
	return index if index >= 0 else 1


func _get_shell_texture(index: int) -> Texture2D:
	var shell_name: String = SHELL_NAMES[index % SHELL_NAMES.size()]
	return _load_asset("res://assets/craftpix/PNG/Effects/%s.png" % shell_name)


func _load_asset(path: String) -> Texture2D:
	if not asset_cache.has(path):
		asset_cache[path] = load(path)
	return asset_cache[path] as Texture2D
