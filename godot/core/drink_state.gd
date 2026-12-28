class_name DrinkState
extends RefCounted

# Pure drink inventory, sip cooldown, and tipsiness recovery rules.

var glasses := 0
var sips_left := PlayerRules.SIPS_PER_GLASS
var tipsiness := 0.0
var sip_ready_at := 0.0


func reset_drink_state() -> void:
	glasses = 0
	sips_left = PlayerRules.SIPS_PER_GLASS
	tipsiness = 0.0
	sip_ready_at = 0.0


func order_glass() -> String:
	if glasses > 0:
		return "already_holding"
	glasses = 1
	sips_left = PlayerRules.SIPS_PER_GLASS
	return "ordered"


func sip_glass(elapsed: float) -> String:
	if glasses <= 0:
		return "empty"
	if elapsed < sip_ready_at:
		return "cooldown"

	sip_ready_at = elapsed + PlayerRules.SIP_COOLDOWN
	sips_left -= 1
	tipsiness = minf(1.0, tipsiness + PlayerRules.SIP_TIPSINESS)
	if sips_left == 0:
		glasses -= 1
		sips_left = PlayerRules.SIPS_PER_GLASS
		return "finished"

	return "sipped"


func sober_over_time(dt: float) -> void:
	tipsiness = maxf(0.0, tipsiness - dt * PlayerRules.SOBERING_RATE)


func recover_tipsiness(amount: float) -> void:
	tipsiness = maxf(0.0, tipsiness - amount)
