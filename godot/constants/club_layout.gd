class_name ClubLayout

# Spatial constants for the club geometry and zone thresholds.

const ENTRANCE_SPAWN := Vector3(-0.35, 0.0, 12.35)
const ENTRANCE_YAW := -PI * 0.5
const ENTRANCE_TURN_Z := 8.5
const ENTRANCE_FADE_DEPTH := 7.0

const BAR_SEAT_POSITION := Vector3(-6.7, 0.0, -8.0)
const BAR_EXIT_POSITION := Vector3(-5.75, 0.0, -8.0)
const BAR_SEAT_YAW := -PI * 0.5
const BAR_SEAT_REACH := 1.65

const BAR_MIN_X := -7.35
const BAR_MAX_X := -5.5
const BAR_MIN_Z := -12.5
const BAR_MAX_Z := -3.5

const SMOKING_ROOM_MIN_X := 10.3
const SMOKING_DOOR_STUB_X := 9.6
const SMOKER_POSITION := Vector3(14.4, 0.0, -11.8)
const SMOKER_REACH := 2.5
const GUEST_INTERACT_REACH := 2.0

const SMOKING_FADE_START_X := 9.5
const RESTROOM_MAX_Z := -24.1
const RESTROOM_INTERACT_Z := -24.5
const RESTROOM_FADE_START_Z := -23.5
const ROOM_FADE_SPAN := 3.0

const TOILET_SPOTS := [
	Vector3(0.5, 0.43, -30.05),
	Vector3(3.5, 0.43, -30.05),
]
const WATER_SPOTS := [
	Vector3(7.7, 1.0, -26.5),
	Vector3(7.7, 1.0, -28.0),
	Vector3(7.7, 1.0, -29.5),
]
const BATHROOM_SPOT_REACH := 1.25

const MAIN_FLOOR_SIZE := Vector3(20.0, 0.16, 32.0)
const MAIN_FLOOR_CENTER := Vector3(0.0, -0.08, -16.0)
const CEILING_HEIGHT := 4.62
const WALL_HEIGHT := 4.7

const SIGNAL_POINTS := [
	Vector3(-5.0, 0.0, -8.0),
	Vector3(3.0, 0.0, -15.0),
	Vector3(-5.0, 0.0, -28.0),
]
const SIGNAL_REACH := 1.65
