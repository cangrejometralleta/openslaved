class_name SmokeState
extends RefCounted

# Pure cigarette sharing, drag cooldown, exhale trigger, and doorway stub-out rules.

var drags_left := 0
var drag_ready_at := 0.0
var exhale_pending := false


func reset_smoke_state() -> void:
	drags_left = 0
	drag_ready_at = 0.0
	exhale_pending = false


func share_or_drag(near_smoker: bool, elapsed: float) -> String:
	if drags_left <= 0:
		if not near_smoker:
			return "too_far"
		drags_left = PlayerRules.DRAGS_PER_CIGARETTE
		return "lit"

	if elapsed < drag_ready_at:
		return "cooldown"

	drag_ready_at = elapsed + PlayerRules.DRAG_COOLDOWN
	exhale_pending = true
	drags_left -= 1
	return "finished" if drags_left == 0 else "dragged"


func is_dragging(elapsed: float) -> bool:
	return elapsed < drag_ready_at - PlayerRules.EXHALE_LEAD_TIME


func poll_exhale(elapsed: float) -> bool:
	if exhale_pending and elapsed >= drag_ready_at - PlayerRules.EXHALE_LEAD_TIME:
		exhale_pending = false
		return true
	return false


func check_door_stub(player_x: float) -> bool:
	if drags_left > 0 and player_x < ClubLayout.SMOKING_DOOR_STUB_X:
		drags_left = 0
		exhale_pending = false
		return true
	return false
