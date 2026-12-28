class_name EyeBlink
extends RefCounted

# Rare, calm blink of an idle screen eye. It only starts while the player keeps looking at it.

const STEADY_LOOK_TIME := 1.5
const REST_TIME := 4.0
const CHANCE_PER_SECOND := 0.05
const CLOSE_TIME := 0.09
const HOLD_TIME := 0.05
const OPEN_TIME := 0.16
const LOOK_SLACK := deg_to_rad(4.0)
const BLINK_TIME := CLOSE_TIME + HOLD_TIME + OPEN_TIME

var _look_time := 0.0
var _rest_left := 0.0
var _blink_time := -1.0 # Negative while the eye is open.


# Returns how closed the eye is, from 0 to 1. roll is a random number from 0 to 1.
func step_blink(dt: float, watched: bool, roll: float) -> float:
	_look_time = _look_time + dt if watched else 0.0
	if _blink_time >= 0.0:
		_blink_time += dt
		if _blink_time >= BLINK_TIME:
			_blink_time = -1.0
			_rest_left = REST_TIME
		return read_closedness()

	_rest_left = maxf(_rest_left - dt, 0.0)
	if _look_time >= STEADY_LOOK_TIME and _rest_left <= 0.0 and roll < 1.0 - exp(-CHANCE_PER_SECOND * dt):
		_blink_time = 0.0
	return read_closedness()


func read_closedness() -> float:
	if _blink_time < 0.0:
		return 0.0
	if _blink_time < CLOSE_TIME:
		return smoothstep(0.0, CLOSE_TIME, _blink_time)
	return 1.0 - smoothstep(CLOSE_TIME + HOLD_TIME, BLINK_TIME, _blink_time)


# reach is the distance around the eye that still counts, so the allowed angle grows as the player comes closer.
static func is_looking_at(eye: Vector3, reach: float, from: Vector3, forward: Vector3) -> bool:
	return forward.angle_to(eye - from) < atan2(reach, from.distance_to(eye)) + LOOK_SLACK
