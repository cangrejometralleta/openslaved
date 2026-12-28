class_name TouchControls
extends Control

# On-screen joystick, action buttons and drag-to-look for phones and tablets. Units are CSS pixels.

signal looked(drag: Vector2)
signal walk_held(held: bool)
signal gyro_pressed

const MARGIN := 14.0
const GAP := 8.0
const STICK_SIZE := 132.0
const STICK_ZONE := Vector2(0.42, 0.5) # Share of the screen where a touch starts the joystick.
const STICK_ZONE_MAX := Vector2(280.0, 300.0)
const COLUMNS := 2

var gyro_button: TouchButton
var _stick: VirtualJoystick
var _buttons: Array[TouchButton] = []
var _look_finger := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_stick()
	build_buttons()
	resized.connect(place_controls)
	visibility_changed.connect(func() -> void: _look_finger = -1)
	place_controls()


func build_stick() -> void:
	_stick = VirtualJoystick.new()
	_stick.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	_stick.joystick_size = STICK_SIZE
	_stick.tip_size = 54.0
	_stick.action_left = &"move_left"
	_stick.action_right = &"move_right"
	_stick.action_up = &"move_forward"
	_stick.action_down = &"move_back"
	var base := TouchButton.make_panel(Color(Palette.CLUB_BLACK, 0.6), int(STICK_SIZE * 0.5))
	var tip := TouchButton.make_panel(Color(Palette.ACCENT_MINT, 0.8), 27)
	for state in ["normal", "pressed"]:
		_stick.add_theme_stylebox_override(state + "_joystick", base)
		_stick.add_theme_stylebox_override(state + "_tip", tip)
	_stick.pressed.connect(func() -> void: walk_held.emit(true))
	_stick.released.connect(func(_push: Vector2) -> void: walk_held.emit(false))
	add_child(_stick)


# Bottom row first: the most used actions sit closest to the right thumb.
func build_buttons() -> void:
	for spec: Array in [
		["Dance", &"toggle_dance"], ["Interact", &"interact"],
		["Beat", &"tap_rhythm"], ["Drink", &"sip_drink"],
		["Sit", &"toggle_seat"], ["Lights", &"toggle_lights"],
	]:
		add_button(TouchButton.make_button(spec[0], spec[1]))
	gyro_button = TouchButton.make_button("Gyro look", &"", Vector2(TouchButton.SIZE.x * 2.0 + GAP, 40.0))
	gyro_button.visible = false
	gyro_button.pressed.connect(func() -> void: gyro_pressed.emit())
	add_button(gyro_button)


func add_button(button: TouchButton) -> void:
	_buttons.append(button)
	add_child(button)


func place_controls() -> void:
	var zone := (size * STICK_ZONE).min(STICK_ZONE_MAX)
	_stick.position = Vector2(0.0, size.y - zone.y)
	_stick.size = zone
	var rest := Vector2(MARGIN + STICK_SIZE * 0.5, zone.y - MARGIN - STICK_SIZE * 0.5)
	_stick.initial_offset_ratio = rest / zone

	var step := TouchButton.SIZE + Vector2(GAP, GAP)
	var corner := size - Vector2(MARGIN, MARGIN) + Vector2(GAP, GAP)
	for idx in range(_buttons.size() - 1):
		var row := idx / COLUMNS
		var column := COLUMNS - idx % COLUMNS
		_buttons[idx].position = corner - Vector2(step.x * column, step.y * (row + 1)) + TouchButton.SIZE * 0.5
	var top_right := _buttons[_buttons.size() - 2].read_area()
	gyro_button.position = Vector2(top_right.position.x - GAP * 0.5, top_right.position.y - GAP - gyro_button.read_area().size.y * 0.5)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if not event.pressed and event.index == _look_finger:
			_look_finger = -1
		elif event.pressed and _look_finger < 0 and is_free_area(event.position):
			_look_finger = event.index
	elif event is InputEventScreenDrag and event.index == _look_finger:
		looked.emit(event.relative)


func is_free_area(point: Vector2) -> bool:
	if _stick.get_rect().has_point(point):
		return false
	return not _buttons.any(func(button: TouchButton) -> bool: return button.visible and button.read_area().has_point(point))
