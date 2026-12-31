extends Node
## Autoloaded as "Music". Owns the single background-music player and swaps
## tracks by id, looping forever. Main.gd calls play_track() with each map's
## track name right after loading it.

const TRACKS := {
	"overworld": preload("res://assets/audio/music_overworld.wav"),
	"battle": preload("res://assets/audio/music_battle.wav"),
}

var current_track := ""

@onready var player: AudioStreamPlayer = $Player


func play_track(track_id: String) -> void:
	if track_id == current_track:
		return
	if not TRACKS.has(track_id):
		push_error("Unknown music track id: %s" % track_id)
		return
	current_track = track_id
	player.stream = TRACKS[track_id]
	player.play()
