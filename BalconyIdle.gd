extends Node2D

# The balcony opens onto a pixel-art garden. The map is generated at 16px
# per tile and scaled up with nearest filtering for a chunky retro look.

enum Tile { GRASS, TALL_GRASS, FLOWERS, PATH, WATER, BUSH, TREE, ROCK, WALL, ROOF, DOOR }

const TILE: int = 16
const PIXEL_SCALE: int = 5
const MAP_W: int = 40
const MAP_H: int = 28
const DOOR_TILE: Vector2i = Vector2i(19, 1)
const BEDROOM_SCENE_PATH: String = "res://main.tscn"
const BEDROOM_BALCONY_SPAWN: String = "BalconyReturnSpawn"
const CAMERA_LIMIT_DEFAULT: int = 10000000

# Offset from the player's origin to the centre of its collision box (see Player.tscn).
const PLAYER_BODY_OFFSET: Vector2 = Vector2(54.0, -35.0)

const SOLID_TILES: Array = [Tile.WATER, Tile.BUSH, Tile.TREE, Tile.ROCK, Tile.WALL, Tile.ROOF]

const C_GRASS: Color = Color8(136, 208, 112)
const C_GRASS_DARK: Color = Color8(104, 184, 88)
const C_GRASS_TUFT: Color = Color8(80, 160, 72)
const C_TALL: Color = Color8(56, 144, 64)
const C_TALL_DARK: Color = Color8(32, 104, 48)
const C_TALL_LIGHT: Color = Color8(112, 200, 96)
const C_PATH: Color = Color8(232, 208, 152)
const C_PATH_DARK: Color = Color8(208, 176, 120)
const C_PATH_EDGE: Color = Color8(184, 152, 96)
const C_WATER: Color = Color8(64, 136, 232)
const C_WATER_DARK: Color = Color8(48, 104, 200)
const C_WATER_LIGHT: Color = Color8(152, 200, 248)
const C_SHORE: Color = Color8(232, 224, 176)
const C_LEAF: Color = Color8(48, 136, 64)
const C_LEAF_DARK: Color = Color8(32, 96, 48)
const C_LEAF_LIGHT: Color = Color8(96, 184, 88)
const C_OUTLINE: Color = Color8(24, 56, 32)
const C_TRUNK: Color = Color8(136, 88, 48)
const C_TRUNK_DARK: Color = Color8(96, 56, 32)
const C_ROCK: Color = Color8(168, 168, 160)
const C_ROCK_DARK: Color = Color8(112, 112, 112)
const C_ROCK_LIGHT: Color = Color8(216, 216, 208)
const C_WALL: Color = Color8(232, 224, 200)
const C_WALL_LINE: Color = Color8(200, 184, 160)
const C_ROOF: Color = Color8(168, 72, 56)
const C_ROOF_DARK: Color = Color8(120, 48, 40)
const C_DOOR: Color = Color8(144, 88, 48)
const C_DOOR_DARK: Color = Color8(88, 48, 24)
const C_KNOB: Color = Color8(248, 216, 96)
const FLOWER_COLORS: Array = [Color8(240, 80, 80), Color8(248, 224, 64), Color8(248, 248, 248), Color8(232, 120, 200)]

var player
var tiles: Array = []
var trees: Array = []
var map_sprite: Sprite2D
var door_area: Area2D
var is_leaving: bool = false
var physics_frames_since_ready: int = 0


func _ready() -> void:
	player = get_node("/root/Player")
	build_map()
	create_map_sprite()
	create_collisions()
	create_door()
	place_spawn()
	set_camera_limits(true)
	player.move_to_requested_spawn(self, "Spawn")

	var audio_player: AudioStreamPlayer = get_node("AudioStreamPlayer")
	audio_player.play()


func _exit_tree() -> void:
	if player != null:
		set_camera_limits(false)


func set_camera_limits(is_active: bool) -> void:
	var camera: Camera2D = player.camera
	camera.limit_left = 0 if is_active else -CAMERA_LIMIT_DEFAULT
	camera.limit_top = 0 if is_active else -CAMERA_LIMIT_DEFAULT
	camera.limit_right = MAP_W * TILE * PIXEL_SCALE if is_active else CAMERA_LIMIT_DEFAULT
	camera.limit_bottom = MAP_H * TILE * PIXEL_SCALE if is_active else CAMERA_LIMIT_DEFAULT


# --- Layout -----------------------------------------------------------------

func build_map() -> void:
	tiles.resize(MAP_W * MAP_H)
	tiles.fill(Tile.GRASS)

	# House wall along the top with the balcony door.
	fill(Rect2i(0, 0, MAP_W, 1), Tile.ROOF)
	fill(Rect2i(0, 1, MAP_W, 1), Tile.WALL)
	set_tile(DOOR_TILE, Tile.DOOR)

	# Paths.
	fill(Rect2i(19, 2, 2, 12), Tile.PATH)
	fill(Rect2i(5, 12, 30, 2), Tile.PATH)
	fill(Rect2i(5, 14, 2, 9), Tile.PATH)
	fill(Rect2i(33, 14, 2, 5), Tile.PATH)
	fill(Rect2i(4, 21, 6, 3), Tile.PATH)

	# Tall grass patches.
	fill(Rect2i(3, 3, 6, 5), Tile.TALL_GRASS)
	fill(Rect2i(28, 3, 7, 4), Tile.TALL_GRASS)
	fill(Rect2i(11, 16, 8, 6), Tile.TALL_GRASS)
	fill(Rect2i(30, 20, 5, 4), Tile.TALL_GRASS)

	# Flower beds.
	fill(Rect2i(12, 3, 5, 2), Tile.FLOWERS)
	fill(Rect2i(22, 3, 4, 2), Tile.FLOWERS)
	fill(Rect2i(22, 9, 3, 2), Tile.FLOWERS)
	fill(Rect2i(8, 14, 3, 3), Tile.FLOWERS)
	fill(Rect2i(20, 22, 4, 2), Tile.FLOWERS)

	# Pond.
	fill(Rect2i(23, 15, 8, 5), Tile.WATER)
	fill(Rect2i(24, 20, 6, 1), Tile.WATER)

	# Hedges either side of the main path, with gaps to walk through.
	fill(Rect2i(9, 9, 8, 1), Tile.BUSH)
	fill(Rect2i(26, 9, 7, 1), Tile.BUSH)
	for bush in [Vector2i(3, 10), Vector2i(36, 10), Vector2i(21, 15), Vector2i(31, 16), Vector2i(8, 23), Vector2i(26, 23)]:
		set_tile(bush, Tile.BUSH)

	for rock in [Vector2i(22, 18), Vector2i(17, 11), Vector2i(35, 14), Vector2i(10, 6)]:
		set_tile(rock, Tile.ROCK)

	# Border of 2x2 trees on the left, right and bottom edges.
	for y in range(2, MAP_H - 1, 2):
		add_tree(Vector2i(0, y))
		add_tree(Vector2i(MAP_W - 2, y))
	for x in range(2, MAP_W - 2, 2):
		add_tree(Vector2i(x, MAP_H - 2))

	# A few trees scattered inside.
	for tree in [Vector2i(14, 6), Vector2i(25, 5), Vector2i(3, 16), Vector2i(34, 6), Vector2i(16, 23), Vector2i(32, 23)]:
		add_tree(tree)


func fill(rect: Rect2i, tile: int) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			set_tile(Vector2i(x, y), tile)


func set_tile(cell: Vector2i, tile: int) -> void:
	if cell.x >= 0 and cell.y >= 0 and cell.x < MAP_W and cell.y < MAP_H:
		tiles[cell.y * MAP_W + cell.x] = tile


func get_tile(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= MAP_W or cell.y >= MAP_H:
		return -1
	return tiles[cell.y * MAP_W + cell.x]


func add_tree(top_left: Vector2i) -> void:
	trees.append(top_left)
	fill(Rect2i(top_left, Vector2i(2, 2)), Tile.TREE)


# --- Rendering --------------------------------------------------------------

func create_map_sprite() -> void:
	var image: Image = Image.create(MAP_W * TILE, MAP_H * TILE, false, Image.FORMAT_RGBA8)

	for y in MAP_H:
		for x in MAP_W:
			draw_tile(image, Vector2i(x, y), get_tile(Vector2i(x, y)))

	for tree in trees:
		draw_tree(image, tree * TILE)

	map_sprite = Sprite2D.new()
	map_sprite.name = "Garden"
	map_sprite.texture = ImageTexture.create_from_image(image)
	map_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_sprite.centered = false
	map_sprite.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	map_sprite.z_index = -1
	add_child(map_sprite)


func draw_tile(image: Image, cell: Vector2i, tile: int) -> void:
	var origin: Vector2i = cell * TILE

	match tile:
		Tile.GRASS, Tile.TREE:
			draw_grass(image, origin, cell)
		Tile.TALL_GRASS:
			draw_tall_grass(image, origin)
		Tile.FLOWERS:
			draw_grass(image, origin, cell)
			draw_flowers(image, origin, cell)
		Tile.PATH:
			draw_path(image, origin, cell)
		Tile.WATER:
			draw_water(image, origin, cell)
		Tile.BUSH:
			draw_grass(image, origin, cell)
			draw_bush(image, origin)
		Tile.ROCK:
			draw_grass(image, origin, cell)
			draw_rock(image, origin)
		Tile.WALL:
			draw_wall(image, origin)
		Tile.ROOF:
			draw_roof(image, origin)
		Tile.DOOR:
			draw_wall(image, origin)
			draw_door(image, origin)


func noise(x: int, y: int) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ 0x5bd1e995
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0xff


func px(image: Image, origin: Vector2i, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < TILE * 2 and y < TILE * 2:
		var p: Vector2i = origin + Vector2i(x, y)
		if p.x < image.get_width() and p.y < image.get_height():
			image.set_pixelv(p, color)


func draw_grass(image: Image, origin: Vector2i, cell: Vector2i) -> void:
	for y in TILE:
		for x in TILE:
			var n: int = noise(origin.x + x, origin.y + y)
			px(image, origin, x, y, C_GRASS_DARK if n < 18 else C_GRASS)

	# Little "v" tufts like classic handheld RPG grass.
	var tufts: Array = [Vector2i(3, 4), Vector2i(10, 11)] if (cell.x + cell.y) % 2 == 0 else [Vector2i(9, 3), Vector2i(4, 10)]
	for tuft in tufts:
		px(image, origin, tuft.x, tuft.y, C_GRASS_TUFT)
		px(image, origin, tuft.x + 1, tuft.y + 1, C_GRASS_TUFT)
		px(image, origin, tuft.x + 2, tuft.y, C_GRASS_TUFT)


func draw_tall_grass(image: Image, origin: Vector2i) -> void:
	# Two rows of pointed leaf clumps per tile.
	const LEAF: Array = [
		"...#....",
		"..#L#...",
		"..#L#.#.",
		".#LL##L#",
		".#LLL#L#",
		"#LLLLLL#",
		"#DLLLLD#",
		"#DDDDDD#",
	]
	for y in TILE:
		for x in TILE:
			px(image, origin, x, y, C_TALL)

	for cy in 2:
		for cx in 2:
			for y in 8:
				for x in 8:
					var ch: String = LEAF[y][x]
					var color: Color
					if ch == "#":
						color = C_TALL_DARK
					elif ch == "L":
						color = C_TALL_LIGHT
					elif ch == "D":
						color = C_TALL
					else:
						continue
					px(image, origin, cx * 8 + x, cy * 8 + y, color)


func draw_flowers(image: Image, origin: Vector2i, cell: Vector2i) -> void:
	var spots: Array = [Vector2i(3, 3), Vector2i(11, 5), Vector2i(6, 11), Vector2i(13, 13)]
	for i in spots.size():
		var spot: Vector2i = spots[i]
		var color: Color = FLOWER_COLORS[(noise(cell.x * 4 + i, cell.y) >> 3) % FLOWER_COLORS.size()]
		px(image, origin, spot.x, spot.y - 1, color)
		px(image, origin, spot.x - 1, spot.y, color)
		px(image, origin, spot.x + 1, spot.y, color)
		px(image, origin, spot.x, spot.y + 1, color)
		px(image, origin, spot.x, spot.y, C_KNOB)
		px(image, origin, spot.x, spot.y + 2, C_GRASS_TUFT)


func draw_path(image: Image, origin: Vector2i, cell: Vector2i) -> void:
	for y in TILE:
		for x in TILE:
			var n: int = noise(origin.x + x, origin.y + y)
			px(image, origin, x, y, C_PATH_DARK if n < 22 else C_PATH)

	# Darker rim where the path meets grass.
	if get_tile(cell + Vector2i.UP) != Tile.PATH and get_tile(cell + Vector2i.UP) != Tile.DOOR:
		for x in TILE: px(image, origin, x, 0, C_PATH_EDGE)
	if get_tile(cell + Vector2i.DOWN) != Tile.PATH:
		for x in TILE: px(image, origin, x, TILE - 1, C_PATH_EDGE)
	if get_tile(cell + Vector2i.LEFT) != Tile.PATH:
		for y in TILE: px(image, origin, 0, y, C_PATH_EDGE)
	if get_tile(cell + Vector2i.RIGHT) != Tile.PATH:
		for y in TILE: px(image, origin, TILE - 1, y, C_PATH_EDGE)


func draw_water(image: Image, origin: Vector2i, cell: Vector2i) -> void:
	for y in TILE:
		for x in TILE:
			px(image, origin, x, y, C_WATER_DARK if (y + cell.x) % 8 == 0 else C_WATER)

	# Ripple highlights.
	var row: int = 4 + (cell.x % 2) * 6
	for x in range(2, 7):
		px(image, origin, x + (cell.y % 2) * 6, row, C_WATER_LIGHT)

	# Sandy shoreline on edges that touch land.
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if get_tile(cell + dir) == Tile.WATER:
			continue
		for i in TILE:
			if dir == Vector2i.UP:
				px(image, origin, i, 0, C_SHORE)
				px(image, origin, i, 1, C_WATER_LIGHT)
			elif dir == Vector2i.DOWN:
				px(image, origin, i, TILE - 1, C_SHORE)
			elif dir == Vector2i.LEFT:
				px(image, origin, 0, i, C_SHORE)
			else:
				px(image, origin, TILE - 1, i, C_SHORE)


func draw_blob(image: Image, origin: Vector2i, center: Vector2, radius: float, base: Color, dark: Color, light: Color) -> void:
	var size: int = int(ceil(center.x + radius)) + 1
	for y in size:
		for x in size:
			var offset: Vector2 = Vector2(x + 0.5, y + 0.5) - center
			var d: float = offset.length()
			if d > radius:
				continue
			var color: Color = base
			if d > radius - 1.2:
				color = C_OUTLINE
			elif offset.x + offset.y > radius * 0.55:
				color = dark
			elif offset.x + offset.y < -radius * 0.7 and (x + y) % 2 == 0:
				color = light
			px(image, origin, x, y, color)


func draw_bush(image: Image, origin: Vector2i) -> void:
	draw_blob(image, origin, Vector2(8.0, 8.5), 7.5, C_LEAF, C_LEAF_DARK, C_LEAF_LIGHT)
	px(image, origin, 5, 6, C_LEAF_LIGHT)
	px(image, origin, 10, 4, C_LEAF_LIGHT)


func draw_rock(image: Image, origin: Vector2i) -> void:
	for y in range(5, 15):
		for x in range(2, 14):
			var offset: Vector2 = Vector2(x + 0.5 - 8.0, (y + 0.5 - 10.0) * 1.3)
			var d: float = offset.length()
			if d > 6.5:
				continue
			var color: Color = C_ROCK
			if d > 5.4:
				color = C_ROCK_DARK
			elif offset.y > 2.0 or offset.x > 3.5:
				color = C_ROCK_DARK
			elif offset.x < -1.0 and offset.y < -1.0:
				color = C_ROCK_LIGHT
			px(image, origin, x, y, color)


func draw_tree(image: Image, origin: Vector2i) -> void:
	# Trunk.
	for y in range(22, 31):
		for x in range(13, 19):
			var color: Color = C_TRUNK_DARK if x == 13 or x == 18 or y == 30 else C_TRUNK
			if x == 16 and y % 3 == 0:
				color = C_TRUNK_DARK
			px(image, origin, x, y, color)

	# Shadow at the base.
	for x in range(10, 22):
		px(image, origin, x, 31, C_GRASS_TUFT)

	# Layered crown.
	draw_blob(image, origin, Vector2(16.0, 13.0), 13.5, C_LEAF, C_LEAF_DARK, C_LEAF_LIGHT)
	for leaf in [Vector2i(9, 8), Vector2i(14, 5), Vector2i(20, 9), Vector2i(11, 14), Vector2i(18, 15)]:
		px(image, origin, leaf.x, leaf.y, C_LEAF_LIGHT)
		px(image, origin, leaf.x + 1, leaf.y, C_LEAF_LIGHT)
		px(image, origin, leaf.x, leaf.y + 1, C_LEAF_DARK)


func draw_wall(image: Image, origin: Vector2i) -> void:
	for y in TILE:
		for x in TILE:
			px(image, origin, x, y, C_WALL_LINE if y % 4 == 3 else C_WALL)
	for x in TILE:
		px(image, origin, x, TILE - 1, C_ROOF_DARK)


func draw_roof(image: Image, origin: Vector2i) -> void:
	for y in TILE:
		for x in TILE:
			var shingle_edge: bool = y % 4 == 3 or (x + int(y / 4) * 4) % 8 == 0
			px(image, origin, x, y, C_ROOF_DARK if shingle_edge else C_ROOF)


func draw_door(image: Image, origin: Vector2i) -> void:
	for y in range(2, TILE):
		for x in range(3, 13):
			var color: Color = C_DOOR
			if x == 3 or x == 12 or y == 2:
				color = C_DOOR_DARK
			elif x == 7 or x == 8:
				color = C_DOOR_DARK if y % 2 == 0 else C_DOOR
			px(image, origin, x, y, color)
	px(image, origin, 10, 9, C_KNOB)


# --- Collisions, door, spawn ------------------------------------------------

func create_collisions() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "GardenBounds"
	add_child(body)
	var cell_size: float = TILE * PIXEL_SCALE

	# Merge horizontal runs of solid tiles into single rectangles.
	for y in MAP_H:
		var run_start: int = -1
		for x in MAP_W + 1:
			var is_solid: bool = x < MAP_W and SOLID_TILES.has(get_tile(Vector2i(x, y)))
			if is_solid and run_start < 0:
				run_start = x
			elif not is_solid and run_start >= 0:
				var shape: RectangleShape2D = RectangleShape2D.new()
				shape.size = Vector2((x - run_start) * cell_size, cell_size)
				var collision: CollisionShape2D = CollisionShape2D.new()
				collision.shape = shape
				collision.position = Vector2((run_start + x) * 0.5 * cell_size, (y + 0.5) * cell_size)
				body.add_child(collision)
				run_start = -1

	# Invisible walls around the outside so nothing slips off the map.
	var world: Vector2 = Vector2(MAP_W, MAP_H) * cell_size
	for rect in [Rect2(-40, 0, 40, world.y), Rect2(world.x, 0, 40, world.y), Rect2(0, -40, world.x, 40), Rect2(0, world.y, world.x, 40)]:
		var edge: RectangleShape2D = RectangleShape2D.new()
		edge.size = rect.size
		var edge_collision: CollisionShape2D = CollisionShape2D.new()
		edge_collision.shape = edge
		edge_collision.position = rect.get_center()
		body.add_child(edge_collision)


func create_door() -> void:
	var cell_size: float = TILE * PIXEL_SCALE
	door_area = Area2D.new()
	door_area.name = "BedroomDoor"
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(cell_size, cell_size * 0.9)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	door_area.position = (Vector2(DOOR_TILE) + Vector2(0.5, 0.6)) * cell_size
	door_area.add_child(collision)
	add_child(door_area)
	door_area.body_entered.connect(_on_door_body_entered)


func place_spawn() -> void:
	var cell_size: float = TILE * PIXEL_SCALE
	var spawn: Marker2D = get_node("Spawn")
	var body_center: Vector2 = Vector2((DOOR_TILE.x + 0.5) * cell_size, 3.4 * cell_size)
	spawn.position = body_center - PLAYER_BODY_OFFSET


func _physics_process(_delta: float) -> void:
	physics_frames_since_ready += 1


func _on_door_body_entered(body: Node2D) -> void:
	# Ignore overlaps from before the player settled at the spawn.
	if is_leaving or body != player or physics_frames_since_ready < 3:
		return

	is_leaving = true
	player.request_scene_spawn(BEDROOM_BALCONY_SPAWN)
	get_tree().change_scene_to_file.call_deferred(BEDROOM_SCENE_PATH)
