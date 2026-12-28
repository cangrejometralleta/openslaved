extends SceneTree

# Headless unit tests for pure core rules.

var failures := 0


func _init() -> void:
	test_rhythm_scores_on_beat_and_builds_multiplier()
	test_rhythm_rejects_duplicate_and_resets_on_miss()
	test_drink_orders_sips_and_empties_after_six_sips()
	test_drink_recovers_tipsiness_without_going_negative()
	test_club_zones_identify_every_room()
	test_room_distance_muffles_audio_outside_dance_floor()
	test_strobe_flash_stays_off_in_gentle_mode()
	test_smoke_shares_six_drags_and_stubs_at_door()
	test_bathroom_auto_starts_and_recovers_after_duration()

	if failures > 0:
		printerr("FAILED: %d assertion(s) failed." % failures)
		quit(1)
		return

	print("OK: all OpenSlaved core tests passed.")
	quit(0)


func assert_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		return
	failures += 1
	printerr("FAIL [%s]: expected %s, got %s" % [label, str(expected), str(actual)])


func assert_close(actual: float, expected: float, tolerance: float, label: String) -> void:
	if absf(actual - expected) <= tolerance:
		return
	failures += 1
	printerr("FAIL [%s]: expected %.4f, got %.4f" % [label, expected, actual])


func test_rhythm_scores_on_beat_and_builds_multiplier() -> void:
	var state := RhythmState.new()
	for beat in range(1, 11):
		var res := state.tap_beat(float(beat) + 0.05, 132.0, float(beat) * 0.45)
		assert_equal(res["status"], "hit", "on-beat tap %d hits" % beat)

	assert_equal(state.combo, 10, "ten hits build combo of 10")
	assert_equal(state.read_multiplier(), 2, "combo of 10 reaches x2 multiplier")


func test_rhythm_rejects_duplicate_and_resets_on_miss() -> void:
	var state := RhythmState.new()
	state.tap_beat(1.0, 132.0, 0.5)
	var dup := state.tap_beat(1.02, 132.0, 0.51)
	assert_equal(dup["status"], "duplicate", "second tap on same beat is ignored")

	var miss := state.tap_beat(1.55, 132.0, 0.8)
	assert_equal(miss["status"], "early", "tap far before beat 2 reports early")
	assert_equal(state.combo, 0, "miss resets combo to zero")


func test_drink_orders_sips_and_empties_after_six_sips() -> void:
	var state := DrinkState.new()
	assert_equal(state.order_glass(), "ordered", "first order gives a glass")
	assert_equal(state.order_glass(), "already_holding", "second order while holding is refused")

	for step in range(5):
		var result := state.sip_glass(float(step) * 1.0)
		assert_equal(result, "sipped", "sip %d succeeds" % (step + 1))

	assert_equal(state.sip_glass(6.0), "finished", "sixth sip empties glass")
	assert_equal(state.glasses, 0, "empty glass leaves zero glasses")
	assert_close(state.tipsiness, 1.0, 0.001, "six sips cap tipsiness at 1.0")


func test_drink_recovers_tipsiness_without_going_negative() -> void:
	var state := DrinkState.new()
	state.tipsiness = 0.4
	state.recover_tipsiness(0.55)
	assert_close(state.tipsiness, 0.0, 0.001, "recovery floors tipsiness at zero")


func test_club_zones_identify_every_room() -> void:
	assert_equal(ClubZones.read_zone_name(Vector3(-0.35, 0.0, 12.35)), "entrance", "spawn is entrance")
	assert_equal(ClubZones.read_zone_name(Vector3(0.0, 0.0, -12.0)), "dance floor", "center is dance floor")
	assert_equal(ClubZones.read_zone_name(Vector3(-6.5, 0.0, -8.0)), "bar", "left counter is bar")
	assert_equal(ClubZones.read_zone_name(Vector3(14.0, 0.0, -9.0)), "smoking room", "east room is smoking room")
	assert_equal(ClubZones.read_zone_name(Vector3(-5.0, 0.0, -28.0)), "restroom", "rear room is restroom")


func test_room_distance_muffles_audio_outside_dance_floor() -> void:
	assert_close(ClubZones.measure_room_distance(Vector3(0.0, 0.0, -12.0)), 0.0, 0.001, "dance floor has zero muffle")
	assert_close(ClubZones.measure_room_distance(Vector3(0.0, 0.0, 7.0)), 1.0, 0.001, "entrance hall is fully muffled")
	assert_close(ClubZones.measure_room_distance(Vector3(12.5, 0.0, -9.0)), 1.0, 0.001, "smoking room is fully muffled")
	assert_close(ClubZones.measure_room_distance(Vector3(-5.0, 0.0, -26.5)), 1.0, 0.001, "restroom is fully muffled")


func test_strobe_flash_stays_off_in_gentle_mode() -> void:
	assert_equal(ClubZones.is_strobe_flash(0.05, true), false, "gentle mode never flashes")
	assert_equal(ClubZones.is_strobe_flash(0.05, false), true, "strobe mode flashes at beat start")
	assert_equal(ClubZones.is_strobe_flash(0.50, false), false, "strobe mode rests between flashes")


func test_smoke_shares_six_drags_and_stubs_at_door() -> void:
	var smoke := SmokeState.new()
	assert_equal(smoke.share_or_drag(false, 1.0), "too_far", "cannot light cigarette far from smoker")
	assert_equal(smoke.share_or_drag(true, 1.0), "lit", "lighting near smoker gives cigarette")
	assert_equal(smoke.drags_left, 6, "fresh cigarette holds 6 drags")
	assert_equal(smoke.share_or_drag(false, 2.0), "dragged", "first drag succeeds")
	assert_equal(smoke.drags_left, 5, "one drag leaves 5")
	assert_equal(smoke.check_door_stub(9.2), true, "leaving smoking room stubs cigarette")
	assert_equal(smoke.drags_left, 0, "stubbed cigarette has 0 drags")


func test_bathroom_auto_starts_and_recovers_after_duration() -> void:
	var bath := BathroomState.new()
	var sink := Vector3(7.7, 0.0, -28.0)
	assert_equal(bath.step_bathroom(sink, false, 1.0)["event"], "waiting", "arriving at sink begins wait")
	assert_equal(bath.step_bathroom(sink, false, 2.3)["event"], "started_water", "1.3s idle auto-starts water")
	var done := bath.step_bathroom(sink, false, 4.4)
	assert_equal(done["event"], "completed_water", "2.0s drinking completes water recovery")
	assert_close(float(done["recovery"]), 0.30, 0.001, "water recovers 0.30 tipsiness")
	assert_equal(bath.step_bathroom(sink, false, 5.0)["event"], "idle", "does not repeat until leaving")

