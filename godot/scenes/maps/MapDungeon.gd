extends Node2D
## Procedurally paints the dungeon's floor and perimeter walls at startup.
## The spawn point (SpawnFromTown) and the door back to town are placed by
## hand in MapDungeon.tscn.

const TILE_SIZE := 32
const WIDTH := 12
const HEIGHT := 9
const DOOR_ROW := 4  # gap in the left-hand wall the town door sits in

const WALL_SCENE := preload("res://scenes/world/Wall.tscn")

const PILLAR_TILES := [Vector2i(5, 2), Vector2i(5, 6), Vector2i(8, 4)]

@onready var ground: TileMap = $Ground
@onready var walls: Node2D = $Walls


func _ready() -> void:
	_paint_ground()
	_build_border_walls()
	_build_pillars()


func _paint_ground() -> void:
	for x in range(WIDTH):
		for y in range(HEIGHT):
			ground.set_cell(0, Vector2i(x, y), 0, Vector2i.ZERO)


func _build_border_walls() -> void:
	for x in range(WIDTH):
		_add_wall(x, 0)
		_add_wall(x, HEIGHT - 1)
	for y in range(HEIGHT):
		_add_wall(WIDTH - 1, y)
		if y != DOOR_ROW:
			_add_wall(0, y)


func _build_pillars() -> void:
	for tile in PILLAR_TILES:
		_add_wall(tile.x, tile.y)


func _add_wall(x: int, y: int) -> void:
	var wall := WALL_SCENE.instantiate()
	wall.position = _tile_to_world(Vector2i(x, y))
	walls.add_child(wall)


func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
