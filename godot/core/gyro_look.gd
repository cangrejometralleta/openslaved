class_name GyroLook
extends RefCounted

# Turns raw browser orientation angles into relative look steps, so dragging can fine-tune on top.

const STEEP_PITCH := 1.45 # Yaw is unstable when the phone points straight up or down.

var _last := Vector2.ZERO
var _calibrated := false


func reset_gyro() -> void:
	_calibrated = false


# Yaw and pitch in Godot's convention, from the browser's alpha, beta and gamma in degrees.
static func read_view_angles(alpha: float, beta: float, gamma: float) -> Vector2:
	var pose := Basis.from_euler(Vector3(deg_to_rad(beta), deg_to_rad(alpha), -deg_to_rad(gamma)))
	var forward := pose * Vector3.DOWN
	return Vector2(atan2(-forward.x, -forward.z), asin(clampf(forward.y, -1.0, 1.0)))


# The first reading only calibrates: whatever the phone points at becomes the current view.
func step_gyro(alpha: float, beta: float, gamma: float) -> Vector2:
	var view := read_view_angles(alpha, beta, gamma)
	var turn := Vector2(wrapf(view.x - _last.x, -PI, PI), view.y - _last.y)
	var usable := _calibrated and absf(view.y) < STEEP_PITCH and absf(_last.y) < STEEP_PITCH
	_last = view
	_calibrated = true
	return turn if usable else Vector2.ZERO
