extends CharacterBody2D
## Classic JRPG-style grid movement: the player advances exactly one tile at
## a time, sliding smoothly to the target cell, and cannot start a new step
## until the current one finishes. Input is read from WASD and the arrow
## keys, bound in code so no editor-authored InputMap is required.

const TILE_SIZE := 32
const TILES_PER_SECOND := 5.0

var is_moving := false
var target_position := Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite2D
@onready var footstep_player: AudioStreamPlayer2D = $FootstepPlayer


func _ready() -> void:
	add_to_group("player")
	target_position = position
	_ensure_input_actions()


func _physics_process(delta: float) -> void:
	if is_moving:
		_advance_towards_target(delta)
	else:
		var direction := _read_direction()
		if direction != Vector2.ZERO:
			_try_step(direction)


## Resets the movement state. Call this after teleporting the player
## (e.g. when a map transition changes global_position directly).
func reset_movement() -> void:
	is_moving = false
	target_position = position


func _read_direction() -> Vector2:
	if Input.is_action_pressed("move_up"):
		return Vector2.UP
	if Input.is_action_pressed("move_down"):
		return Vector2.DOWN
	if Input.is_action_pressed("move_left"):
		return Vector2.LEFT
	if Input.is_action_pressed("move_right"):
		return Vector2.RIGHT
	return Vector2.ZERO


func _try_step(direction: Vector2) -> void:
	_update_facing(direction)
	var motion := direction * TILE_SIZE
	var collision := move_and_collide(motion, true)
	if collision == null:
		target_position = position + motion
		is_moving = true
		footstep_player.play()


func _advance_towards_target(delta: float) -> void:
	var step := TILES_PER_SECOND * TILE_SIZE * delta
	position = position.move_toward(target_position, step)
	if position.is_equal_approx(target_position):
		position = target_position
		is_moving = false


func _update_facing(direction: Vector2) -> void:
	if direction == Vector2.LEFT:
		sprite.flip_h = true
	elif direction == Vector2.RIGHT:
		sprite.flip_h = false


func _ensure_input_actions() -> void:
	_bind_action("move_up", KEY_W, KEY_UP)
	_bind_action("move_down", KEY_S, KEY_DOWN)
	_bind_action("move_left", KEY_A, KEY_LEFT)
	_bind_action("move_right", KEY_D, KEY_RIGHT)


func _bind_action(action_name: String, key_a: Key, key_b: Key) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for key in [key_a, key_b]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action_name, event)
