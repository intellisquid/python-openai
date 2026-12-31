extends Area2D
## Placed on a map to send the player to another map. Detects the player
## entering its cell and asks the world controller (via the Events bus) to
## swap the active map and drop the player at the matching spawn point.

@export var target_map: String = ""
@export var target_spawn: String = "PlayerStart"

var _triggered := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	Sfx.play_door_chime()
	Events.map_transition_requested.emit(target_map, target_spawn)
