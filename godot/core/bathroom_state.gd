class_name BathroomState
extends RefCounted

# Pure restroom spot proximity, auto-wait start, cancellation, and sobering completion.

var active_kind := ""
var active_spot := Vector3.ZERO
var started_at := 0.0
var wait_spot := Vector3.INF
var wait_started_at := 0.0
var completed_spot := Vector3.INF


func reset_bathroom_state() -> void:
	active_kind = ""
	active_spot = Vector3.ZERO
	started_at = 0.0
	wait_spot = Vector3.INF
	wait_started_at = 0.0
	completed_spot = Vector3.INF


func find_nearest_spot(pos: Vector3) -> Dictionary:
	var flat := Vector2(pos.x, pos.z)
	for spot: Vector3 in ClubLayout.WATER_SPOTS:
		if flat.distance_to(Vector2(spot.x, spot.z)) < ClubLayout.BATHROOM_SPOT_REACH:
			return {"kind": "water", "spot": spot}
	for spot: Vector3 in ClubLayout.TOILET_SPOTS:
		if flat.distance_to(Vector2(spot.x, spot.z)) < ClubLayout.BATHROOM_SPOT_REACH:
			return {"kind": "toilet", "spot": spot}
	return {}


func start_explicit(pos: Vector3, elapsed: float) -> String:
	if not active_kind.is_empty():
		return "busy"
	var near := find_nearest_spot(pos)
	if near.is_empty():
		return "none"
	begin_action(near["kind"], near["spot"], elapsed)
	return "started_" + active_kind


func begin_action(kind: String, spot: Vector3, elapsed: float) -> void:
	active_kind = kind
	active_spot = spot
	started_at = elapsed
	completed_spot = Vector3.INF
	wait_spot = Vector3.INF


func step_bathroom(pos: Vector3, moving: bool, elapsed: float) -> Dictionary:
	var near := find_nearest_spot(pos)
	var near_vec: Vector3 = near.get("spot", Vector3.INF)
	if near_vec != completed_spot:
		completed_spot = Vector3.INF

	if active_kind.is_empty():
		return check_auto_start(near, near_vec, moving, elapsed)

	return advance_active(pos, elapsed)


func check_auto_start(near: Dictionary, near_vec: Vector3, moving: bool, elapsed: float) -> Dictionary:
	if near.is_empty() or moving or near_vec == completed_spot:
		wait_spot = Vector3.INF
		return {"event": "idle"}

	if wait_spot != near_vec:
		wait_spot = near_vec
		wait_started_at = elapsed
	elif elapsed - wait_started_at >= PlayerRules.BATHROOM_AUTO_DELAY:
		begin_action(near["kind"], near_vec, elapsed)
		return {"event": "started_" + active_kind}

	return {"event": "waiting"}


func advance_active(pos: Vector3, elapsed: float) -> Dictionary:
	var dist := Vector2(pos.x, pos.z).distance_to(Vector2(active_spot.x, active_spot.z))
	if dist >= ClubLayout.BATHROOM_SPOT_REACH:
		active_kind = ""
		return {"event": "cancelled"}

	var duration := PlayerRules.WATER_DURATION if active_kind == "water" else PlayerRules.TOILET_DURATION
	var progress := (elapsed - started_at) / duration
	if progress < 1.0:
		return {"event": "active", "kind": active_kind, "spot": active_spot, "progress": progress}

	var done_kind := active_kind
	var recovery := PlayerRules.WATER_RECOVERY if done_kind == "water" else PlayerRules.TOILET_RECOVERY
	completed_spot = active_spot
	active_kind = ""
	wait_spot = Vector3.INF
	return {"event": "completed_" + done_kind, "recovery": recovery}
