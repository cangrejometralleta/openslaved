class_name ClubPlayer
extends CharacterBody3D

# First-person club walker with mouse look, left-click interact, bar seating, and held items.

signal interact_clicked

@onready var _camera: Camera3D = $Camera3D
@onready var hands: PlayerHands = $Camera3D/Hands

var active := false
var dancing := false
var seated_at_bar := false
var is_moving := false
var analog_pace := false # The touch joystick scales the pace by how far it is pushed.
var _pitch := 0.0
var _elapsed := 0.0


func reset_player() -> void:
	position = ClubLayout.ENTRANCE_SPAWN
	rotation.y = ClubLayout.ENTRANCE_YAW
	_pitch = 0.0
	_camera.rotation = Vector3.ZERO
	dancing = false
	seated_at_bar = false
	is_moving = false
	_elapsed = 0.0


# Portrait phones crop the sides, so they get a taller view to keep the room readable.
func fit_view(view_size: Vector2) -> void:
	_camera.fov = PlayerRules.PORTRAIT_FOV if view_size.x < view_size.y else PlayerRules.LANDSCAPE_FOV


func read_forward_flat() -> Vector3:
	var forward := -transform.basis.z
	return Vector3(forward.x, 0.0, forward.z).normalized()


func toggle_bar_seat() -> String:
	if seated_at_bar:
		leave_bar_seat()
		return "stood"
	if not ClubZones.can_sit_at_bar(position):
		return "too_far"

	seated_at_bar = true
	dancing = false
	position = ClubLayout.BAR_SEAT_POSITION
	rotation.y = ClubLayout.BAR_SEAT_YAW
	return "seated"


func leave_bar_seat() -> void:
	seated_at_bar = false
	position = ClubLayout.BAR_EXIT_POSITION


func _unhandled_input(event: InputEvent) -> void:
	# Touches also arrive as emulated mouse events; TouchControls handles those.
	if not active or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		turn_view(-event.relative * PlayerRules.MOUSE_SENSITIVITY)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			interact_clicked.emit()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func turn_view(turn: Vector2) -> void:
	rotate_y(turn.x)
	_pitch = clampf(_pitch + turn.y, -PlayerRules.MAX_PITCH, PlayerRules.MAX_PITCH)


func step_player(dt: float, beat_count: float, tipsiness: float, toilet_tilt: bool, gentle_mode: bool) -> void:
	if not active:
		return
	_elapsed += dt
	apply_turn_keys(dt)
	is_moving = apply_walk_velocity()
	update_camera_pose(is_moving, beat_count, tipsiness, toilet_tilt, gentle_mode)


func apply_turn_keys(dt: float) -> void:
	var turn := Input.get_axis("turn_right", "turn_left")
	if not is_zero_approx(turn):
		rotate_y(turn * PlayerRules.KEY_TURN_RATE * dt)


func apply_walk_velocity() -> bool:
	var axis := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if axis.is_zero_approx():
		velocity = Vector3.ZERO
		return false

	if seated_at_bar:
		leave_bar_seat()
	dancing = false

	var speed := PlayerRules.RUN_SPEED if Input.is_action_pressed("sprint") else PlayerRules.WALK_SPEED
	if analog_pace:
		speed = PlayerRules.RUN_SPEED * axis.length()
	var direction := (transform.basis * Vector3(axis.x, 0.0, axis.y)).normalized()
	velocity = Vector3(direction.x * speed, 0.0, direction.z * speed)
	move_and_slide()
	return true


func update_camera_pose(moving: bool, beat_count: float, tipsiness: float, toilet_tilt: bool, gentle_mode: bool) -> void:
	var base_height := PlayerRules.SEAT_EYE_HEIGHT if seated_at_bar else PlayerRules.STAND_EYE_HEIGHT
	var dance_phase := beat_count * TAU
	var bob := absf(sin(_elapsed * PlayerRules.BOB_FREQUENCY)) * PlayerRules.BOB_AMPLITUDE if moving else (sin(dance_phase) * 0.08 if dancing else 0.0)
	var sway := sin(_elapsed * PlayerRules.SWAY_FREQUENCY) * PlayerRules.SWAY_AMPLITUDE if moving else (sin(dance_phase * 0.5) * 0.06 if dancing else 0.0)
	var dizzy := 0.0 if gentle_mode else tipsiness
	var extra_pitch := -0.22 if toilet_tilt else 0.0

	_camera.position.y = base_height + bob
	_camera.rotation = Vector3(
		_pitch + extra_pitch + sin(_elapsed * 0.85) * dizzy * 0.065,
		sin(_elapsed * 0.6) * dizzy * 0.055,
		sway + sin(_elapsed * 1.2) * dizzy * 0.105
	)
