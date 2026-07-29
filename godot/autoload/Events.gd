extends Node
## Global signal bus. Autoloaded as "Events" so any node (map doors, the
## world controller, UI, etc.) can communicate without direct references.

signal map_transition_requested(map_id: String, spawn_point: String)
