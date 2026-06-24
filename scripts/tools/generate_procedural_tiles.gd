extends SceneTree

const TILE_SIZE: int = 64
const VARIANTS_PER_BIOME: int = 3
const BIOME_COUNT: int = 5
const ROAD_TILE_INDEX: int = BIOME_COUNT * VARIANTS_PER_BIOME
const OUTPUT_PATH: String = "res://art/generated/world_tiles.png"

func _init() -> void:
	var atlas_width := TILE_SIZE * (ROAD_TILE_INDEX + 1)
	var atlas := Image.create(atlas_width, TILE_SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0.0, 0.0, 0.0, 0.0))

	_generate_biome_tiles(atlas)
	_generate_road_tile(atlas)

	var error := atlas.save_png(OUTPUT_PATH)

	if error != OK:
		printerr("Failed to save procedural tiles: %s" % error)
		quit(1)
		return

	print("Generated procedural tiles: %s" % OUTPUT_PATH)
	quit(0)

func _generate_biome_tiles(atlas: Image) -> void:
	for biome_id in range(BIOME_COUNT):
		for variant in range(VARIANTS_PER_BIOME):
			var tile_index := biome_id * VARIANTS_PER_BIOME + variant
			var tile_origin := Vector2i(tile_index * TILE_SIZE, 0)
			_fill_tile(atlas, tile_origin, _get_biome_base_color(biome_id, variant))
			_add_ground_noise(atlas, tile_origin, biome_id, variant)
			_add_biome_details(atlas, tile_origin, biome_id, variant)

func _generate_road_tile(atlas: Image) -> void:
	var tile_origin := Vector2i(ROAD_TILE_INDEX * TILE_SIZE, 0)
	_fill_tile(atlas, tile_origin, Color(0.46, 0.34, 0.19))
	_add_ground_noise_to_rect(atlas, tile_origin, Color(0.62, 0.49, 0.29), 180, 901)
	_draw_horizontal_band(atlas, tile_origin, 20, 43, Color(0.68, 0.52, 0.30))
	_add_ground_noise_to_rect(atlas, tile_origin, Color(0.36, 0.25, 0.16), 80, 1102)
	_draw_crack(atlas, tile_origin, Vector2i(8, 37), Vector2i(55, 28), Color(0.28, 0.20, 0.13))

func _fill_tile(atlas: Image, tile_origin: Vector2i, color: Color) -> void:
	for x in range(TILE_SIZE):
		for y in range(TILE_SIZE):
			atlas.set_pixel(tile_origin.x + x, tile_origin.y + y, color)

func _get_biome_base_color(biome_id: int, variant: int) -> Color:
	var variant_shift := float(variant - 1) * 0.035

	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			return Color(0.26 + variant_shift, 0.50 + variant_shift, 0.24)
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return Color(0.12, 0.56 + variant_shift, 0.41)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return Color(0.24 + variant_shift, 0.17, 0.26 + variant_shift)
		BiomeType.Id.YIN_MIST_SWAMP:
			return Color(0.10, 0.30 + variant_shift, 0.33 + variant_shift)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return Color(0.47 + variant_shift, 0.44 + variant_shift, 0.36)
		_:
			return Color(0.4, 0.4, 0.4)

func _add_ground_noise(atlas: Image, tile_origin: Vector2i, biome_id: int, variant: int) -> void:
	var light_color := _get_biome_base_color(biome_id, variant).lightened(0.14)
	var dark_color := _get_biome_base_color(biome_id, variant).darkened(0.16)
	_add_ground_noise_to_rect(atlas, tile_origin, light_color, 120, biome_id * 83 + variant * 17)
	_add_ground_noise_to_rect(atlas, tile_origin, dark_color, 90, biome_id * 131 + variant * 29)

func _add_ground_noise_to_rect(
	atlas: Image,
	tile_origin: Vector2i,
	color: Color,
	count: int,
	seed_value: int
) -> void:
	for index in range(count):
		var point := _seeded_point(seed_value, index)
		var radius := 1 + int(_hash(seed_value, index + 31) % 3)
		_draw_disc(atlas, tile_origin, point, radius, color)

func _add_biome_details(atlas: Image, tile_origin: Vector2i, biome_id: int, variant: int) -> void:
	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			_add_grass_strokes(atlas, tile_origin, Color(0.44, 0.68, 0.32), 14, variant)
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			_add_bamboo_strokes(atlas, tile_origin, variant)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			_add_root_cracks(atlas, tile_origin, Color(0.11, 0.08, 0.10), variant)
		BiomeType.Id.YIN_MIST_SWAMP:
			_add_swamp_pools(atlas, tile_origin, variant)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			_add_wasteland_marks(atlas, tile_origin, variant)

func _add_grass_strokes(
	atlas: Image,
	tile_origin: Vector2i,
	color: Color,
	count: int,
	variant: int
) -> void:
	for index in range(count):
		var point := _seeded_point(200 + variant, index)
		var end := point + Vector2i((_hash(300, index) % 5) - 2, -3 - (_hash(301, index) % 4))
		_draw_line(atlas, tile_origin, point, end, color)

func _add_bamboo_strokes(atlas: Image, tile_origin: Vector2i, variant: int) -> void:
	for index in range(5):
		var x := 8 + int(_hash(410 + variant, index) % 48)
		var color := Color(0.55, 0.86, 0.50)
		_draw_line(atlas, tile_origin, Vector2i(x, 7), Vector2i(x + ((_hash(411, index) % 5) - 2), 57), color)
		_draw_line(atlas, tile_origin, Vector2i(x - 4, 20), Vector2i(x + 6, 17), Color(0.32, 0.72, 0.42))
		_draw_line(atlas, tile_origin, Vector2i(x + 3, 39), Vector2i(x - 7, 36), Color(0.32, 0.72, 0.42))

func _add_root_cracks(atlas: Image, tile_origin: Vector2i, color: Color, variant: int) -> void:
	for index in range(4):
		var start := _seeded_point(520 + variant, index)
		var end := start + Vector2i((_hash(521, index) % 31) - 15, (_hash(522, index) % 25) - 12)
		_draw_crack(atlas, tile_origin, start, end, color)

func _add_swamp_pools(atlas: Image, tile_origin: Vector2i, variant: int) -> void:
	for index in range(3):
		var center := _seeded_point(640 + variant, index)
		var radius := 5 + int(_hash(641, index) % 6)
		_draw_disc(atlas, tile_origin, center, radius, Color(0.08, 0.22, 0.27))
		_draw_disc(atlas, tile_origin, center + Vector2i(2, -1), max(2, radius - 3), Color(0.16, 0.39, 0.39))

func _add_wasteland_marks(atlas: Image, tile_origin: Vector2i, variant: int) -> void:
	for index in range(5):
		var start := _seeded_point(760 + variant, index)
		var end := start + Vector2i((_hash(761, index) % 23) - 11, (_hash(762, index) % 17) - 8)
		_draw_line(atlas, tile_origin, start, end, Color(0.28, 0.27, 0.24))

	for index in range(2):
		var point := _seeded_point(780 + variant, index)
		_draw_line(atlas, tile_origin, point, point + Vector2i(2, -8), Color(0.72, 0.70, 0.62))

func _draw_horizontal_band(atlas: Image, tile_origin: Vector2i, start_y: int, end_y: int, color: Color) -> void:
	for x in range(TILE_SIZE):
		for y in range(start_y, end_y + 1):
			if _hash(x + y * 17, y) % 100 < 84:
				atlas.set_pixel(tile_origin.x + x, tile_origin.y + y, color)

func _draw_disc(atlas: Image, tile_origin: Vector2i, center: Vector2i, radius: int, color: Color) -> void:
	for x in range(center.x - radius, center.x + radius + 1):
		for y in range(center.y - radius, center.y + radius + 1):
			if x < 0 or y < 0 or x >= TILE_SIZE or y >= TILE_SIZE:
				continue

			if Vector2(float(x), float(y)).distance_to(Vector2(float(center.x), float(center.y))) > float(radius):
				continue

			atlas.set_pixel(tile_origin.x + x, tile_origin.y + y, color)

func _draw_crack(atlas: Image, tile_origin: Vector2i, start: Vector2i, end: Vector2i, color: Color) -> void:
	var middle := Vector2i((start.x + end.x) / 2, (start.y + end.y) / 2)
	middle += Vector2i((_hash(start.x, end.y) % 11) - 5, (_hash(end.x, start.y) % 11) - 5)
	_draw_line(atlas, tile_origin, start, middle, color)
	_draw_line(atlas, tile_origin, middle, end, color)

func _draw_line(atlas: Image, tile_origin: Vector2i, start: Vector2i, end: Vector2i, color: Color) -> void:
	var points: int = maxi(abs(end.x - start.x), abs(end.y - start.y)) + 1

	for index in range(points):
		var t := 0.0

		if points > 1:
			t = float(index) / float(points - 1)

		var x: int = int(round(lerpf(float(start.x), float(end.x), t)))
		var y: int = int(round(lerpf(float(start.y), float(end.y), t)))

		if x < 0 or y < 0 or x >= TILE_SIZE or y >= TILE_SIZE:
			continue

		atlas.set_pixel(tile_origin.x + x, tile_origin.y + y, color)

func _seeded_point(seed_value: int, index: int) -> Vector2i:
	return Vector2i(
		int(_hash(seed_value, index * 3 + 11) % TILE_SIZE),
		int(_hash(seed_value, index * 5 + 23) % TILE_SIZE)
	)

func _hash(a: int, b: int) -> int:
	var value := int(a * 374761393 + b * 668265263)
	value = (value ^ (value >> 13)) * 1274126177
	value = value ^ (value >> 16)
	return abs(value)
