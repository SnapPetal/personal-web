class_name OpenWorld
extends RefCounted

const CHUNK_SIZE := 512.0
const GROUND_TILE_SIZE := 256.0
const BLENDER_ASSET_DIR := "res://assets/blender/"
const WORLD1_TERRAIN_TILES := [
	"terrain_w1_grass_01.png",
	"terrain_w1_grass_02.png",
	"terrain_w1_dirt_01.png",
	"terrain_w1_rocky_01.png"
]


static func draw_infinite_ground(
	canvas: Node2D, camera_pos: Vector2, viewport_size: Vector2, load_asset: Callable
) -> void:
	var half_view := viewport_size / 2.0
	var top_left := camera_pos - half_view
	var start_tx := int(floorf(top_left.x / GROUND_TILE_SIZE))
	var start_ty := int(floorf(top_left.y / GROUND_TILE_SIZE))
	var end_tx := int(floorf((top_left.x + viewport_size.x) / GROUND_TILE_SIZE)) + 1
	var end_ty := int(floorf((top_left.y + viewport_size.y) / GROUND_TILE_SIZE)) + 1
	var end_x := top_left.x + viewport_size.x + GROUND_TILE_SIZE
	var end_y := top_left.y + viewport_size.y + GROUND_TILE_SIZE

	for ty in range(start_ty, end_ty + 1):
		for tx in range(start_tx, end_tx + 1):
			var tile_file: String = WORLD1_TERRAIN_TILES[world1_terrain_index(tx, ty)]
			var world_pos := Vector2(float(tx) * GROUND_TILE_SIZE, float(ty) * GROUND_TILE_SIZE)
			var screen_pos := world_pos - camera_pos + half_view
			canvas.draw_texture_rect(
				load_asset.call(BLENDER_ASSET_DIR + tile_file),
				Rect2(screen_pos, Vector2(GROUND_TILE_SIZE, GROUND_TILE_SIZE)),
				false,
				Color(0.92, 0.94, 0.92, 1.0)
			)

	var grid_color := Color(0.75, 0.85, 0.90, 0.08)
	var gx := floorf(top_left.x / CHUNK_SIZE) * CHUNK_SIZE
	while gx < end_x:
		var sx := gx - camera_pos.x + half_view.x
		canvas.draw_line(Vector2(sx, 0.0), Vector2(sx, viewport_size.y), grid_color, 1.0)
		gx += CHUNK_SIZE
	var gy := floorf(top_left.y / CHUNK_SIZE) * CHUNK_SIZE
	while gy < end_y:
		var sy := gy - camera_pos.y + half_view.y
		canvas.draw_line(Vector2(0.0, sy), Vector2(viewport_size.x, sy), grid_color, 1.0)
		gy += CHUNK_SIZE


static func world1_terrain_index(tx: int, ty: int) -> int:
	if tx >= 0 and tx <= 1 and ty >= 0 and ty <= 1:
		return 2
	var bx := int(floorf(float(tx) / 2.0))
	var by := int(floorf(float(ty) / 2.0))
	var biome := chunk_hash(bx, by, 701) % 10
	if biome < 4:
		return 0
	if biome < 7:
		return 1
	if biome < 9:
		return 2
	return 3


static func draw_open_world_props(
	canvas: Node2D, camera_pos: Vector2, viewport_size: Vector2, load_asset: Callable
) -> void:
	var half_view := viewport_size / 2.0
	var top_left := camera_pos - half_view - Vector2(128.0, 128.0)
	var bottom_right := camera_pos + half_view + Vector2(128.0, 128.0)
	var min_cx := int(floorf(top_left.x / CHUNK_SIZE))
	var max_cx := int(floorf(bottom_right.x / CHUNK_SIZE))
	var min_cy := int(floorf(top_left.y / CHUNK_SIZE))
	var max_cy := int(floorf(bottom_right.y / CHUNK_SIZE))

	for cx in range(min_cx, max_cx + 1):
		for cy in range(min_cy, max_cy + 1):
			_draw_chunk_decor(canvas, cx, cy, camera_pos, half_view, load_asset)


static func _draw_chunk_decor(
	canvas: Node2D, cx: int, cy: int, camera_pos: Vector2, half_view: Vector2, load_asset: Callable
) -> void:
	var origin := Vector2(float(cx) * CHUNK_SIZE, float(cy) * CHUNK_SIZE)
	var track_pos := (
		origin
		+ Vector2(
			64.0 + chunk_frac(cx, cy, 1) * (CHUNK_SIZE - 128.0),
			64.0 + chunk_frac(cx, cy, 2) * (CHUNK_SIZE - 128.0)
		)
	)
	var track_idx := 1 + (chunk_hash(cx, cy, 3) & 1)
	var track_path := "res://assets/craftpix/PNG/Effects/Tire_Track_%02d.png" % track_idx
	canvas.draw_texture_rect(
		load_asset.call(track_path),
		Rect2(track_pos - camera_pos + half_view - Vector2(28.0, 28.0), Vector2(56.0, 56.0)),
		false,
		Color(0.15, 0.20, 0.28, 0.36)
	)
	if not (cx == 0 and cy == 0) and (chunk_hash(cx, cy, 5) % 3) == 0:
		var crater_pos := (
			origin
			+ Vector2(
				96.0 + chunk_frac(cx, cy, 6) * (CHUNK_SIZE - 192.0),
				96.0 + chunk_frac(cx, cy, 7) * (CHUNK_SIZE - 192.0)
			)
		)
		var crater_size := 52.0 + chunk_frac(cx, cy, 8) * 34.0
		canvas.draw_set_transform(crater_pos - camera_pos + half_view, chunk_frac(cx, cy, 9) * TAU)
		canvas.draw_texture_rect(
			load_asset.call(BLENDER_ASSET_DIR + "terrain_w1_crater.png"),
			Rect2(
				Vector2(-crater_size / 2.0, -crater_size / 2.0), Vector2(crater_size, crater_size)
			),
			false,
			Color(1.0, 1.0, 1.0, 0.82)
		)
		canvas.draw_set_transform(Vector2.ZERO, 0.0)

	var prop_files := ["pine_tree.png", "rock_outcrop.png", "supply_crate.png"]
	var prop_sizes := [54.0, 44.0, 28.0]
	var prop_count := 3 + (chunk_hash(cx, cy, 4) % 3)
	for i in range(prop_count):
		var salt := 10 + i * 7
		var world_pos := (
			origin
			+ Vector2(
				40.0 + chunk_frac(cx, cy, salt) * (CHUNK_SIZE - 80.0),
				40.0 + chunk_frac(cx, cy, salt + 1) * (CHUNK_SIZE - 80.0)
			)
		)
		if cx == 0 and cy == 0 and world_pos.distance_to(Vector2(256.0, 256.0)) < 140.0:
			continue
		var kind_roll := chunk_hash(cx, cy, salt + 2) % 10
		var kind := 0 if kind_roll < 5 else (1 if kind_roll < 8 else 2)
		var size: float = prop_sizes[kind] * (0.85 + chunk_frac(cx, cy, salt + 3) * 0.30)
		var rot := chunk_frac(cx, cy, salt + 4) * TAU
		var screen_pos := world_pos - camera_pos + half_view
		canvas.draw_circle(
			screen_pos + Vector2(3.0, 4.0), size * 0.36, Color(0.03, 0.05, 0.06, 0.35)
		)
		canvas.draw_set_transform(screen_pos, rot)
		canvas.draw_texture_rect(
			load_asset.call(BLENDER_ASSET_DIR + prop_files[kind]),
			Rect2(Vector2(-size / 2.0, -size / 2.0), Vector2(size, size)),
			false
		)
		canvas.draw_set_transform(Vector2.ZERO, 0.0)


static func draw_wall_asset(canvas: Node2D, wall_rect: Rect2, load_asset: Callable) -> void:
	var shadow_rect := Rect2(wall_rect.position + Vector2(3.0, 4.0), wall_rect.size)
	canvas.draw_rect(shadow_rect, Color(0.03, 0.05, 0.07, 0.42), true)
	if wall_rect.size.x >= 50.0 and wall_rect.size.y >= 50.0:
		canvas.draw_texture_rect(
			load_asset.call(BLENDER_ASSET_DIR + "bunker_block.png"), wall_rect, false
		)
		return
	var barrier_texture: Texture2D = load_asset.call(BLENDER_ASSET_DIR + "concrete_barrier.png")
	if wall_rect.size.x >= wall_rect.size.y:
		var seg_width: float = maxf(wall_rect.size.y * 2.5, 48.0)
		var cursor_x: float = wall_rect.position.x
		var end_x: float = wall_rect.position.x + wall_rect.size.x
		while cursor_x < end_x:
			var draw_w: float = minf(seg_width, end_x - cursor_x)
			canvas.draw_texture_rect(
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
			canvas.draw_set_transform(center, PI / 2.0)
			canvas.draw_texture_rect(
				barrier_texture,
				Rect2(-draw_h / 2.0, -wall_rect.size.x / 2.0, draw_h, wall_rect.size.x),
				false
			)
			canvas.draw_set_transform(Vector2.ZERO, 0.0)
			cursor_y += seg_height


static func walls_near(world_pos: Vector2, chunk_radius: int) -> Array[Rect2]:
	var center_cx := int(floorf(world_pos.x / CHUNK_SIZE))
	var center_cy := int(floorf(world_pos.y / CHUNK_SIZE))
	var walls: Array[Rect2] = []
	for cx in range(center_cx - chunk_radius, center_cx + chunk_radius + 1):
		for cy in range(center_cy - chunk_radius, center_cy + chunk_radius + 1):
			walls.append_array(walls_for_chunk(cx, cy))
	return walls


static func walls_for_chunk(cx: int, cy: int) -> Array[Rect2]:
	var ox := float(cx) * CHUNK_SIZE
	var oy := float(cy) * CHUNK_SIZE
	if cx == 0 and cy == 0:
		return [
			Rect2(ox + 48.0, oy + 48.0, 140.0, 24.0),
			Rect2(ox + CHUNK_SIZE - 188.0, oy + CHUNK_SIZE - 72.0, 140.0, 24.0)
		]
	var layout := chunk_hash(cx, cy, 99) % 5
	var off_x := 64.0 + chunk_frac(cx, cy, 100) * (CHUNK_SIZE - 268.0)
	var off_y := 64.0 + chunk_frac(cx, cy, 101) * (CHUNK_SIZE - 268.0)
	match layout:
		0:
			return [Rect2(ox + off_x, oy + off_y, 96.0, 96.0)]
		1:
			return [Rect2(ox + off_x, oy + off_y, 140.0, 24.0)]
		2:
			return [Rect2(ox + off_x, oy + off_y, 24.0, 140.0)]
		3:
			return [
				Rect2(ox + 72.0, oy + 72.0, 96.0, 96.0), Rect2(ox + 296.0, oy + 360.0, 140.0, 24.0)
			]
		_:
			return [
				Rect2(ox + 80.0, oy + 340.0, 140.0, 24.0), Rect2(ox + 360.0, oy + 80.0, 24.0, 140.0)
			]


static func chunk_hash(cx: int, cy: int, salt: int) -> int:
	var h := (cx * 374761393) ^ (cy * 668265263) ^ (salt * 1442695041)
	h = (h ^ (h >> 13)) * 1274126177
	return abs(h ^ (h >> 16))


static func chunk_frac(cx: int, cy: int, salt: int) -> float:
	return float(chunk_hash(cx, cy, salt) % 10000) / 10000.0
