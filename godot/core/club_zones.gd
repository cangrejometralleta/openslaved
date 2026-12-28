class_name ClubZones
extends RefCounted

# Pure spatial queries for club rooms, acoustic distance, and bar reach.


static func read_zone_name(pos: Vector3) -> String:
	if pos.z > 0.0:
		return "entrance"
	if pos.x > ClubLayout.SMOKING_ROOM_MIN_X:
		return "smoking room"
	if pos.z < ClubLayout.RESTROOM_MAX_Z:
		return "restroom"
	if is_at_bar(pos):
		return "bar"
	return "dance floor"


static func is_at_bar(pos: Vector3) -> bool:
	var in_x := pos.x < ClubLayout.BAR_MAX_X and pos.x > ClubLayout.BAR_MIN_X
	var in_z := pos.z < ClubLayout.BAR_MAX_Z and pos.z > ClubLayout.BAR_MIN_Z
	return in_x and in_z


static func can_sit_at_bar(pos: Vector3) -> bool:
	var flat := Vector2(pos.x, pos.z)
	var stool := Vector2(ClubLayout.BAR_SEAT_POSITION.x, ClubLayout.BAR_SEAT_POSITION.z)
	return flat.distance_to(stool) < ClubLayout.BAR_SEAT_REACH


static func measure_room_distance(pos: Vector3) -> float:
	var restroom := clampf((-pos.z + ClubLayout.RESTROOM_FADE_START_Z) / ClubLayout.ROOM_FADE_SPAN, 0.0, 1.0)
	var smoking := clampf((pos.x - ClubLayout.SMOKING_FADE_START_X) / ClubLayout.ROOM_FADE_SPAN, 0.0, 1.0)
	var entrance := clampf(pos.z / ClubLayout.ENTRANCE_FADE_DEPTH, 0.0, 1.0)
	return maxf(restroom, maxf(smoking, entrance))


static func is_strobe_flash(beat_count: float, gentle_mode: bool) -> bool:
	if gentle_mode:
		return false
	var cycle_pos := fposmod(beat_count, RhythmRules.STROBE_CYCLE_BEATS)
	return cycle_pos < RhythmRules.STROBE_FLASH_WINDOW
