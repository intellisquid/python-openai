extends Node
## Autoloaded as "AudioDevice". Picks a working audio output device at
## startup instead of leaving it to however Godot's own default guess
## landed, and remembers the choice across runs in a small user:// config
## file (Godot's ConfigFile is INI format) so there's no picker UI needed
## on every boot. Falls back to the first available device if the saved
## one is no longer present (e.g. headphones unplugged, OS default changed).

const CONFIG_PATH := "user://audio_device.cfg"
const SECTION := "audio"
const KEY := "output_device"


func _ready() -> void:
	var devices := AudioServer.get_output_device_list()
	if devices.is_empty():
		return

	var saved := _load_saved_device()
	if saved != "" and devices.has(saved):
		AudioServer.set_output_device(saved)
	elif not devices.has(AudioServer.get_output_device()):
		# Godot's own pick isn't in the enumerated list - force a valid one.
		AudioServer.set_output_device(devices[0])

	_save_device(AudioServer.get_output_device())


func _load_saved_device() -> String:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return ""
	return config.get_value(SECTION, KEY, "")


func _save_device(device_name: String) -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)  # Ignore errors; starts fresh if missing.
	config.set_value(SECTION, KEY, device_name)
	config.save(CONFIG_PATH)
