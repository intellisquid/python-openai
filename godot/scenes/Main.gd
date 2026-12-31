extends Node2D
## Entry point. Owns the persistent Player and swaps map scenes in and out
## of MapContainer in response to Events.map_transition_requested, placing
## the player at the requested spawn Marker2D each time.

const MAPS := {
	"town": preload("res://scenes/maps/MapTown.tscn"),
	"dungeon": preload("res://scenes/maps/MapDungeon.tscn"),
}

const MUSIC_TRACKS := {
	"town": "overworld",
	"dungeon": "battle",
}

const STARTING_MAP := "town"
const STARTING_SPAWN := "PlayerStart"

var current_map: Node2D

@onready var map_container: Node2D = $MapContainer
@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	Events.map_transition_requested.connect(_on_map_transition_requested)
	_load_map(STARTING_MAP, STARTING_SPAWN)


func _on_map_transition_requested(map_id: String, spawn_point: String) -> void:
	# Doors fire this from an Area2D.body_entered callback, which runs while
	# the physics server is still flushing queries. Adding/removing the
	# colliders of a whole new map synchronously at that point triggers
	# "Can't change this state while flushing queries" errors, so defer the
	# actual swap to the next idle frame.
	_load_map.call_deferred(map_id, spawn_point)


func _load_map(map_id: String, spawn_point: String) -> void:
	if not MAPS.has(map_id):
		push_error("Unknown map id: %s" % map_id)
		return

	if current_map:
		current_map.queue_free()

	current_map = MAPS[map_id].instantiate()
	map_container.add_child(current_map)

	var spawn := current_map.get_node_or_null(spawn_point)
	if spawn:
		player.global_position = spawn.global_position
	player.reset_movement()

	if MUSIC_TRACKS.has(map_id):
		Music.play_track(MUSIC_TRACKS[map_id])
