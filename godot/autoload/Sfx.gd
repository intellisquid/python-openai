extends Node
## Autoloaded as "Sfx". A tiny one-shot sound player for events whose source
## node (e.g. a Door) may be freed moments after triggering the sound - so
## the AudioStreamPlayer can't simply be a child of that node.

const DOOR_CHIME := preload("res://assets/audio/sfx_door.wav")

@onready var player: AudioStreamPlayer = $Player


func play_door_chime() -> void:
	play(DOOR_CHIME)


func play(stream: AudioStream) -> void:
	player.stream = stream
	player.play()
