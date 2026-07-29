extends Node2D
## Procedurally paints the town's ground and perimeter walls at startup.
## Spawn points (PlayerStart, SpawnFromDungeon) and the door to the
## dungeon are placed by hand in MapTown.tscn.

const TILE_SIZE := 32
const WIDTH := 16
const HEIGHT := 12
const DOOR_ROW := 6  # gap in the right-hand wall the dungeon door sits in

const WALL_SCENE := preload("res://scenes/world/Wall.tscn")
const TREE_SCENE := preload("res://scenes/world/Tree.tscn")

const TREE_TILES := [Vector2i(6, 3), Vector2i(6, 4), Vector2i(10, 8)]

@onready var ground: TileMap = $Ground
@onready var walls: Node2D = $Walls


func _ready() -> void:
	_paint_ground()
	_build_border_walls()
	_build_trees()


func _paint_ground() -> void:
	for x in range(WIDTH):
		for y in range(HEIGHT):
			ground.set_cell(0, Vector2i(x, y), 0, Vector2i.ZERO)


func _build_border_walls() -> void:
	for x in range(WIDTH):
		_add_wall(x, 0)
		_add_wall(x, HEIGHT - 1)
	for y in range(HEIGHT):
		_add_wall(0, y)
		if y != DOOR_ROW:
			_add_wall(WIDTH - 1, y)


func _build_trees() -> void:
	for tile in TREE_TILES:
		var tree := TREE_SCENE.instantiate()
		tree.position = _tile_to_world(tile)
		walls.add_child(tree)


func _add_wall(x: int, y: int) -> void:
	var wall := WALL_SCENE.instantiate()
	wall.position = _tile_to_world(Vector2i(x, y))
	walls.add_child(wall)


func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
