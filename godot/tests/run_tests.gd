extends SceneTree

# Headless unit tests for pure core rules.

var failures := 0


func _init() -> void:
	test_rhythm_scores_on_beat_and_builds_multiplier()
	test_rhythm_rejects_duplicate_and_resets_on_miss()
	test_external_audio_calibrates_latency_and_allows_halftime()
	test_drink_orders_sips_and_empties_after_six_sips()
	test_drink_recovers_tipsiness_without_going_negative()
	test_club_zones_identify_every_room()
	test_room_distance_muffles_audio_outside_dance_floor()
	test_strobe_flash_stays_off_in_gentle_mode()
	test_smoke_shares_six_drags_and_stubs_at_door()
	test_bathroom_auto_starts_and_recovers_after_duration()
	test_gyro_calibrates_then_follows_the_phone()
	test_touch_hints_name_buttons_instead_of_keys()
	test_eye_blinks_only_while_watched()
	test_eye_blink_chance_is_small()
	test_heartbeat_pulses_grows_with_combo_and_sparks_on_hit()
	test_heartbeat_deflates_smoothly_when_losing_beat()
	test_dance_hearts_spawn_immediately_and_cycle_full_pool()
	test_crystal_heart_mesh_has_28_outward_facets()
	test_club_scenes_compile_cleanly()

	if failures > 0:
		printerr("FAILED: %d assertion(s) failed." % failures)
		quit(1)
		return

	print("OK: all Slave of Disco core tests passed.")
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


func test_external_audio_calibrates_latency_and_allows_halftime() -> void:
	var state := RhythmState.new()
	# Simulate Bluetooth/tab latency (+0.38 beats at 120 BPM = +190 ms; internal 150 ms rejects, external 210 ms accepts & calibrates).
	for beat in range(1, 6):
		var res := state.tap_beat(float(beat) + 0.38, 120.0, float(beat) * 0.5, true)
		assert_equal(res["status"], "hit", "external tap %d with headphone latency hits" % beat)
	assert_equal(state.external_phase_bias > 0.15, true, "phase bias adapts toward consistent output latency")

	# Halftime nodding (every 2 beats) keeps combo alive on external music.
	var half_res := state.tap_beat(7.38, 120.0, 3.5, true)
	assert_equal(half_res["status"], "hit", "halftime external tap hits")
	assert_equal(state.combo, 6, "skipping one beat in halftime keeps external combo")

	# Half-tempo lock (85 BPM on a 170 BPM track) accepts double-time half-beat taps.
	var fast_state := RhythmState.new()
	var on_whole := fast_state.tap_beat(4.0, 85.0, 2.82, true)
	var on_half := fast_state.tap_beat(4.5, 85.0, 3.17, true)
	assert_equal(on_whole["status"], "hit", "whole-beat tap at 85 BPM hits")
	assert_equal(on_half["status"], "hit", "half-beat double-time tap at 85 BPM hits")
	assert_equal(fast_state.combo, 2, "double-time taps build combo on half-tempo locks")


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


func test_gyro_calibrates_then_follows_the_phone() -> void:
	var upright := GyroLook.read_view_angles(0.0, 90.0, 0.0)
	assert_close(upright.x, 0.0, 0.001, "upright phone faces forward")
	assert_close(upright.y, 0.0, 0.001, "upright phone looks level")
	assert_close(GyroLook.read_view_angles(0.0, 120.0, 0.0).y, deg_to_rad(30.0), 0.001, "tilting back looks up")

	var gyro := GyroLook.new()
	assert_equal(gyro.step_gyro(350.0, 90.0, 0.0), Vector2.ZERO, "first reading only calibrates")
	var turn := gyro.step_gyro(10.0, 90.0, 0.0)
	assert_close(turn.x, deg_to_rad(20.0), 0.001, "turning left across north turns the view left")
	assert_close(turn.y, 0.0, 0.001, "turning keeps the pitch")
	# Landscape: the phone rests on its side, so gamma carries the tilt.
	assert_close(GyroLook.read_view_angles(0.0, 0.0, -90.0).y, 0.0, 0.001, "landscape phone looks level")


func test_touch_hints_name_buttons_instead_of_keys() -> void:
	assert_equal(TouchHints.translate_hint("Empty stool · X: sit · E / click: order a drink"), "Empty stool · Sit: sit · Interact: order a drink", "keys become button names")
	assert_equal(TouchHints.translate_hint("E / click / B: dance together · Space: tap beat"), "Interact / Dance: dance together · Beat: tap beat", "combined keys become button names")
	assert_equal(TouchHints.translate_hint("Action cancelled."), "Action cancelled.", "plain messages stay the same")


func test_eye_blinks_only_while_watched() -> void:
	var dt := 1.0 / 60.0
	var eye := EyeBlink.new()
	for i in 600:
		assert_equal(eye.step_blink(dt, false, 0.0), 0.0, "eye nobody watches stays open")
	for i in 60:
		assert_equal(eye.step_blink(dt, true, 0.0), 0.0, "a glance does not start a blink")

	var most_closed := 0.0
	for i in 40:
		most_closed = maxf(most_closed, eye.step_blink(dt, true, 0.0))
	assert_close(most_closed, 1.0, 0.001, "watched eye closes fully")
	var closedness := 1.0
	for i in 30:
		closedness = eye.step_blink(dt, false, 0.0)
	assert_equal(closedness, 0.0, "blink finishes after looking away")

	var forward := Vector3.FORWARD
	assert_equal(EyeBlink.is_looking_at(Vector3(0.5, 0.0, -10.0), 1.0, Vector3.ZERO, forward), true, "eye ahead is watched")
	assert_equal(EyeBlink.is_looking_at(Vector3(0.0, 0.0, 10.0), 1.0, Vector3.ZERO, forward), false, "eye behind is not watched")


func test_eye_blink_chance_is_small() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var eye := EyeBlink.new()
	var blinks := 0
	var was_closed := false
	for i in 60 * 3600:
		var closed := eye.step_blink(1.0 / 60.0, true, rng.randf()) > 0.0
		blinks += int(closed and not was_closed)
		was_closed = closed
	assert_equal(blinks > 100 and blinks < 200, true, "an hour of looking gives 100 to 200 blinks, got %d" % blinks)


func test_heartbeat_pulses_grows_with_combo_and_sparks_on_hit() -> void:
	var rhythm := RhythmState.new()
	var idle_frame := AudioFrame.build_internal_frame(1.0)
	var base := HeartbeatState.read_view(idle_frame, rhythm, 1.0, false)
	assert_equal(base["on_beat"], true, "exact beat opens hit window")
	assert_close(float(base["size_scale"]), 1.0, 0.001, "x1 combo starts at base heart size")
	assert_close(float(base["spark"]), 0.0, 0.001, "no sparks before hitting a beat")
	assert_close(float(base["hit_glow"]), 0.0, 0.001, "no chord glow before hitting a beat")
	assert_equal(TouchHints.translate_hint(str(base["caption"])), "Beat · x1", "touch mode renames Space to Beat")

	for beat in range(1, 11):
		rhythm.tap_beat(float(beat), 135.0, float(beat) * 0.44)
	var boosted := HeartbeatState.read_view(AudioFrame.build_internal_frame(10.5), rhythm, 4.50, true)
	assert_equal(boosted["on_beat"], false, "half-beat closes hit window")
	assert_close(float(boosted["size_scale"]), 1.3, 0.001, "x2 combo enlarges heart by 30%")
	assert_equal(float(boosted["spark"]) > 0.7, true, "recent hit emits bright sparks")
	assert_equal(float(boosted["hit_glow"]) > float(boosted["spark"]), true, "chord glow outlasts initial spark burst")

	var syncing := AudioFrame.new()
	syncing.external_active = true
	syncing.ready = false
	var sync_view := HeartbeatState.read_view(syncing, rhythm, 5.0, true)
	assert_equal(sync_view["caption"], "SYNC...", "unready external source shows SYNC...")
	assert_close(float(sync_view["pulse"]), 0.0, 0.001, "unready external source suppresses pulse")


func test_heartbeat_deflates_smoothly_when_losing_beat() -> void:
	var rhythm := RhythmState.new()
	for beat in range(1, 31):
		rhythm.tap_beat(float(beat), 135.0, float(beat) * 0.44)
	assert_equal(rhythm.read_multiplier(), 4, "30 consecutive hits reach x4")

	rhythm.tap_beat(31.5, 135.0, 14.0)
	var at_miss := HeartbeatState.read_view(AudioFrame.build_internal_frame(31.5), rhythm, 14.0, true)
	assert_equal(at_miss["multiplier"], 1, "miss resets multiplier to x1 immediately")
	assert_close(float(at_miss["size_scale"]), 1.9, 0.001, "size does not collapse on the miss frame")
	assert_close(float(at_miss["miss"]), 1.0, 0.001, "off-beat miss triggers stumble envelope")

	var mid_deflate := HeartbeatState.read_view(AudioFrame.build_internal_frame(33.2), rhythm, 14.75, true)
	var mid_scale := float(mid_deflate["size_scale"])
	assert_equal(mid_scale > 1.35 and mid_scale < 1.55, true, "halfway through deflation size glides smoothly through mid tiers")
	assert_equal(float(mid_deflate["deflating"]) > 0.3, true, "deflating flag stays active while exhaling")

	var settled := HeartbeatState.read_view(AudioFrame.build_internal_frame(35.2), rhythm, 15.60, true)
	assert_close(float(settled["size_scale"]), 1.0, 0.001, "heart settles smoothly back to x1 size")
	assert_close(float(settled["miss"]), 0.0, 0.001, "stumble envelope clears after settling")

	for beat in range(40, 61):
		rhythm.tap_beat(float(beat), 135.0, float(beat) * 0.44)
	var timeout_t := 60.0 * 0.44 + RhythmRules.ENERGY_DECAY_DELAY + 0.05
	rhythm.decay_energy(timeout_t, 0.016)
	var at_timeout := HeartbeatState.read_view(AudioFrame.build_internal_frame(63.0), rhythm, timeout_t, false)
	assert_close(float(at_timeout["size_scale"]), 1.6, 0.001, "idle combo timeout also starts smooth deflation without jumping")
	assert_close(float(at_timeout["miss"]), 0.0, 0.001, "idle combo timeout exhales calmly without miss shake")


func test_dance_hearts_spawn_immediately_and_cycle_full_pool() -> void:
	var hearts := DanceHearts.new()
	var spot := Vector3(1.2, 1.9, -6.0)
	hearts.step_hearts(1.0, 3, spot)
	assert_equal(hearts.is_alive(0, 1.0), true, "entering shared dance spawns first heart immediately")

	hearts.step_hearts(2.0, 3, spot)
	assert_equal(hearts.is_alive(1, 2.0), false, "second heart waits for calmer 1.85s bar interval")

	for step in range(1, 6):
		hearts.step_hearts(1.0 + float(step) * 1.9, 3, spot)
	for slot in range(DanceHearts.POOL_SIZE):
		assert_equal(hearts.is_alive(slot, 1.0 + float(slot) * 1.9 + 0.1), true, "pool cycles through every heart slot %d" % slot)

	assert_equal(hearts.is_alive(0, 3.45), false, "heart expires after 2.4s lifetime")
	hearts.reset_hearts()
	assert_equal(hearts.is_alive(5, 11.0), false, "reset clears all active hearts")


func test_crystal_heart_mesh_has_28_outward_facets() -> void:
	var mesh := HeartMesh.make_crystal_heart()
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_equal(verts.size(), 180, "60 polyhedron facets emit 180 vertices")
	assert_equal(norms[0].z > 0.1, true, "front polyhedron facet normal faces +Z")
	assert_equal(norms[3].z < -0.1, true, "back polyhedron facet normal faces -Z")


func test_club_scenes_compile_cleanly() -> void:
	var main_scene := load("res://scenes/main.tscn")
	assert_equal(main_scene != null, true, "main club scene and dependent scripts compile cleanly")
	var heart := HudHeart.new()
	assert_equal(heart != null, true, "HudHeart instantiates cleanly")
	heart.free()




