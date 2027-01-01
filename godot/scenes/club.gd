class_name ClubMain
extends Node3D

# Top-level club coordinator connecting player, core rules, crowd, interactions, lights, and HUD.

@onready var _player: ClubPlayer = $Player
@onready var _guests: ClubGuests = $Guests
@onready var _interactions: ClubInteractions = $Interactions
@onready var _effects: ClubEffects = $Effects
@onready var _lights: ClubLights = $Lights
@onready var _hud: ClubHud = $Hud

var _audio := AudioProvider.new()
var _motion := MotionProvider.new()
var _gyro := GyroLook.new()
var _gyro_on := false
var _gyro_deadline := 0.0
var _rhythm := RhythmState.new()
var _drink := DrinkState.new()
var _smoke := SmokeState.new()
var _bathroom := BathroomState.new()
var _playing := false
var _gentle_mode := true
var _elapsed := 0.0
var _message_until := 0.0


func _ready() -> void:
	_effects.world_mat = ClubBuilder.make_world_material()
	ClubBuilder.build_club_geometry($World, _effects.world_mat)
	_audio.connect_audio_bridge()
	_motion.connect_motion_bridge()
	_hud.entry_chosen.connect(start_club_session)
	_hud.touch_enabled.connect(connect_touch_controls)
	_player.interact_clicked.connect(handle_club_interact)
	_player.reset_player()
	var init_chord := _effects.select_active_chord(0.0, true)
	_guests.apply_risograph_chord(init_chord, 0.0)
	if _motion.is_touch_primary():
		_hud.enable_touch()
	# Debug builds skip the entry menu; release builds always show the strobe warning.
	if OS.is_debug_build():
		_hud.choose_entry(false)


func start_club_session(gentle_mode: bool) -> void:
	_gentle_mode = gentle_mode
	_playing = true
	_elapsed = 0.0
	_rhythm.reset_rhythm_state()
	_drink.reset_drink_state()
	_smoke.reset_smoke_state()
	_bathroom.reset_bathroom_state()
	_guests.reset_guest_drinks()
	_interactions.reset_interactions()
	_player.reset_player()
	_player.active = true
	if _hud.touch == null:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_audio.start_club_audio()
	post_hint("Follow the floor stripe around the corners · mouse or J/R to look", 6.0)


func connect_touch_controls() -> void:
	_hud.touch.looked.connect(func(drag: Vector2) -> void: _player.turn_view(-drag * PlayerRules.TOUCH_SENSITIVITY))
	_hud.touch.walk_held.connect(func(held: bool) -> void: _player.analog_pace = held)
	_hud.touch.gyro_button.visible = _motion.has_motion_sensor()
	_hud.touch.gyro_pressed.connect(toggle_gyro_look)
	var fit := func() -> void: _player.fit_view(Vector2(get_window().size))
	get_window().size_changed.connect(fit)
	fit.call()


func toggle_gyro_look() -> void:
	if _gyro_on:
		stop_gyro_look("Gyro off · drag to look")
		return
	_gyro_on = true
	_gyro_deadline = _elapsed + PlayerRules.GYRO_WAIT
	_gyro.reset_gyro()
	_motion.start_motion()
	_hud.touch.gyro_button.lit = true
	post_hint("Gyro on · tilt to look · drag to fine-tune", 4.0)


func stop_gyro_look(message: String) -> void:
	_gyro_on = false
	_motion.stop_motion()
	_hud.touch.gyro_button.lit = false
	post_hint(message, 3.0)


func step_gyro_look() -> void:
	if not _gyro_on:
		return
	var angles := _motion.read_orientation()
	if angles.size() == 3:
		_gyro_deadline = INF
		_player.turn_view(_gyro.step_gyro(angles[0], angles[1], angles[2]))
	elif _motion.was_denied():
		stop_gyro_look("Motion access was denied · drag to look")
	elif _elapsed > _gyro_deadline:
		# iOS shows a permission dialog first, so keep listening: readings may still arrive.
		_gyro_deadline = INF
		post_hint("Waiting for the motion sensor · drag to look", 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event.is_action_pressed("release_cursor"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif event.is_action_pressed("toggle_lights"):
		toggle_light_mode()
	elif event.is_action_pressed("toggle_hud"):
		var shown := _hud.toggle_hud_chrome()
		_audio.set_hud_visible(shown)
	elif event.is_action_pressed("toggle_video_crop"):
		var cropped := _effects.toggle_video_crop()
		post_hint("Screen zoom: YouTube player crop (V to reset)" if cropped else "Screen zoom: full tab (V to crop)", 2.5)
	elif event.is_action_pressed("toggle_music_source"):
		_audio.open_music_source()
	elif event.is_action_pressed("tap_rhythm"):
		handle_rhythm_tap()
	elif event.is_action_pressed("toggle_dance"):
		toggle_player_dance()
	elif event.is_action_pressed("interact"):
		handle_club_interact()
	elif event.is_action_pressed("sip_drink"):
		handle_drink_sip()
	elif event.is_action_pressed("toggle_seat"):
		handle_bar_seat()


func _physics_process(dt: float) -> void:
	if not _playing:
		return
	_elapsed += dt
	var frame := _audio.read_audio_frame(dt)
	var hit_pulse := maxf(frame.pulse, AudioFrame.measure_beat_pulse(frame.beat))

	_rhythm.decay_energy(_elapsed, dt, frame.external_active)
	_drink.sober_over_time(dt)
	var toilet_tilt := _bathroom.active_kind == "toilet"
	step_gyro_look()
	_player.step_player(dt, frame.beat, _drink.tipsiness, toilet_tilt, _gentle_mode)

	var bath_step := step_smoking_and_bathroom()
	var chord := _effects.select_active_chord(frame.beat, _gentle_mode)
	_guests.apply_risograph_chord(chord, hit_pulse)
	var partner := _guests.find_nearest_dancer(_player.position) if _player.dancing else {}
	var partner_idx := int(partner.get("index", -1))
	var hit_glow := HeartbeatState.read_hit_glow(_rhythm, _elapsed)
	_guests.update_all_guests(dt, _elapsed, frame.beat, hit_pulse, _player.position, _gentle_mode, partner_idx)
	_interactions.step_visuals(dt, _elapsed, frame.beat, hit_pulse, bath_step, _player.position, partner, chord, hit_glow)
	update_player_hands()

	var room_distance := ClubZones.measure_room_distance(_player.position)
	var dance_drive := clampf(_rhythm.energy + (0.35 if _player.dancing else 0.0), 0.0, 1.0)
	_audio.update_room_distance(room_distance)
	_audio.update_synth_dynamics(dance_drive, _drink.tipsiness)
	_lights.update_club_lights(frame.beat, _rhythm.energy, _gentle_mode)
	var video := _audio.poll_projection_video()
	_effects.set_projection_video(video)
	_effects.update_idle_eyes(dt, _player.get_node("Camera3D"), ClubZones.read_zone_name(_player.position), video != null)
	_effects.update_club_effects(dt, frame.beat, hit_pulse, frame.melody, maxf(_rhythm.energy, frame.energy), _player.position, room_distance, _drink.tipsiness, _gentle_mode, chord)
	refresh_club_hud(frame, chord, room_distance)


func step_smoking_and_bathroom() -> Dictionary:
	if _smoke.poll_exhale(_elapsed):
		var forward := _player.read_forward_flat()
		var mouth := _player.position + Vector3(0.0, 1.5, 0.0) + forward * 0.35
		_interactions.emit_smoke_burst(mouth, forward * 1.4, 5)
	if _smoke.check_door_stub(_player.position.x):
		post_hint("You stub it out at the door.", 3.0)

	var step := _bathroom.step_bathroom(_player.position, _player.is_moving, _elapsed)
	apply_bathroom_event(step)
	return step


func apply_bathroom_event(step: Dictionary) -> void:
	var ev := str(step.get("event", ""))
	if ev == "started_water":
		_player.dancing = false
		post_hint("Drinking water... stay by the sink.", PlayerRules.WATER_DURATION)
	elif ev == "started_toilet":
		_player.dancing = false
		post_hint("Stay here to finish · look around freely.", PlayerRules.TOILET_DURATION)
	elif ev == "cancelled":
		post_hint("Action cancelled.", 2.0)
	elif ev == "completed_water":
		_drink.recover_tipsiness(float(step.get("recovery", PlayerRules.WATER_RECOVERY)))
		post_hint("Water helps you steady yourself.", 3.5)
	elif ev == "completed_toilet":
		_drink.recover_tipsiness(float(step.get("recovery", PlayerRules.TOILET_RECOVERY)))
		post_hint("You feel steadier. Back to the dance floor.", 3.5)


func update_player_hands() -> void:
	var sipping := _elapsed < _drink.sip_ready_at
	var dragging := _smoke.is_dragging(_elapsed)
	var drag_active := _elapsed < _smoke.drag_ready_at
	_player.hands.update_held_items(_elapsed, _drink.glasses, sipping, _smoke.drags_left, dragging, drag_active)


func toggle_light_mode() -> void:
	_gentle_mode = not _gentle_mode
	var text := "Gentle mode · flashes off" if _gentle_mode else "Strobes active · L to disable"
	post_hint(text, 4.0)


func toggle_player_dance() -> void:
	_player.dancing = not _player.dancing
	_audio.resonate_audio()
	post_hint("Dancing · walk to stop" if _player.dancing else "Walking again.", 3.0)


func handle_rhythm_tap() -> void:
	_player.dancing = true
	var frame := _audio.read_audio_frame(0.0)
	if frame.external_active and not frame.ready:
		post_hint("Listening for the beat...", 2.0)
		return

	var res := _rhythm.tap_beat(frame.beat, frame.bpm, _elapsed, frame.external_active)
	if res["status"] == "hit":
		post_hint("x%d · %d consecutive beats · Space: keep the rhythm" % [res["multiplier"], _rhythm.combo], 1.5)
	elif res["status"] == "early" or res["status"] == "late":
		post_hint("%s · wait for the beat" % res["status"].capitalize(), 1.2)


func handle_club_interact() -> void:
	if _player.seated_at_bar or ClubZones.is_at_bar(_player.position):
		order_bar_drink()
	elif _player.position.z < ClubLayout.RESTROOM_INTERACT_Z:
		trigger_restroom_spot()
	elif _player.position.x > ClubLayout.SMOKING_ROOM_MIN_X:
		trigger_smoking_room()
	else:
		interact_with_crowd()


func order_bar_drink() -> void:
	var outcome := _drink.order_glass()
	if outcome == "ordered":
		_audio.resonate_audio()
		post_hint("One glass. Q: sip · E / click near someone: share it.", 4.0)
	else:
		post_hint("You already have a glass. Q: sip · E / click near someone: share it.", 3.0)


func trigger_restroom_spot() -> void:
	var outcome := _bathroom.start_explicit(_player.position, _elapsed)
	if outcome == "started_water":
		_player.dancing = false
		post_hint("Drinking water... stay by the sink.", PlayerRules.WATER_DURATION)
	elif outcome == "started_toilet":
		_player.dancing = false
		post_hint("Stay here to finish · look around freely.", PlayerRules.TOILET_DURATION)
	elif outcome == "none":
		post_hint("Water sinks on the right · toilets in the rear stalls.", 3.5)


func trigger_smoking_room() -> void:
	var dist := Vector2(_player.position.x, _player.position.z).distance_to(Vector2(ClubLayout.SMOKER_POSITION.x, ClubLayout.SMOKER_POSITION.z))
	var outcome := _smoke.share_or_drag(dist <= ClubLayout.SMOKER_REACH, _elapsed)
	if outcome == "too_far":
		post_hint("Someone is smoking on the far bench. Walk over · E / click to join.", 3.5)
	elif outcome == "lit":
		_player.dancing = false
		_audio.resonate_audio()
		post_hint("They light a cigarette for you. E / click: take a drag.", 4.0)
	elif outcome == "dragged":
		post_hint("%d drags left · E / click: take a drag" % _smoke.drags_left, 3.0)
	elif outcome == "finished":
		post_hint("Last drag. Stubbed out · E / click near them for another.", 4.0)


func interact_with_crowd() -> void:
	var near := _guests.find_nearest_dancer(_player.position)
	if near.is_empty():
		return
	if _drink.glasses <= 0:
		_player.dancing = true
		_audio.resonate_audio()
		post_hint("Dancing together · Space: tap the beat · B: stop", 3.0)
		return

	var res := _guests.give_dancer_drink(near, _elapsed)
	if res == "still_drinking":
		post_hint("They are still drinking. Give them a moment.", 2.5)
		return
	_drink.glasses -= 1
	_drink.sips_left = PlayerRules.SIPS_PER_GLASS
	_player.dancing = true
	_audio.resonate_audio()
	post_hint("They take your glass and drink! Dancing together · Space: tap beat.", 4.0)


func handle_drink_sip() -> void:
	if not _bathroom.active_kind.is_empty():
		return
	var outcome := _drink.sip_glass(_elapsed)
	if outcome == "empty":
		post_hint("Your glass is empty. E / click at the bar to order.", 3.0)
	elif outcome == "sipped":
		post_hint("A sip. %d sips left · Q: drink" % _drink.sips_left, 3.0)
	elif outcome == "finished":
		post_hint("Glass empty. E / click at the bar for another.", 3.0)


func handle_bar_seat() -> void:
	var outcome := _player.toggle_bar_seat()
	if outcome == "seated":
		post_hint("E / click: order · Q: sip · X: stand up", 4.0)
	elif outcome == "stood":
		post_hint("Back on your feet.", 2.0)


func post_hint(message: String, duration: float) -> void:
	_message_until = _elapsed + duration
	_hud.show_hint(message)


func refresh_club_hud(frame: AudioFrame, chord: Array, room_distance: float) -> void:
	var zone := ClubZones.read_zone_name(_player.position)
	var past_turn := _player.position.z > 0.0 and _player.position.z < ClubLayout.ENTRANCE_TURN_Z
	var intense := (not _gentle_mode) and (past_turn or room_distance < 0.7)
	var flash := ClubZones.is_strobe_flash(frame.beat, _gentle_mode)
	_hud.show_status(zone, _gentle_mode, _rhythm.read_multiplier(), _drink.glasses, _drink.sips_left, _elapsed)
	_hud.show_heartbeat(frame, _rhythm, _elapsed, _player.dancing, chord, intense, flash)
	if _elapsed >= _message_until:
		_hud.show_hint(build_context_hint(zone))


func build_context_hint(zone: String) -> String:
	if _player.seated_at_bar:
		return "E / click: order a glass · Q: sip · X: stand up"
	if ClubZones.can_sit_at_bar(_player.position):
		return "Empty stool · X: sit · E / click: order a drink"
	if zone == "bar":
		return "BAR · E / click: get a drink · Q: sip"
	if zone == "smoking room":
		if _smoke.drags_left > 0:
			return "E / click: take a drag (%d left) · leave room to stub out" % _smoke.drags_left
		var dist := Vector2(_player.position.x, _player.position.z).distance_to(Vector2(ClubLayout.SMOKER_POSITION.x, ClubLayout.SMOKER_POSITION.z))
		return "E / click: share a smoke" if dist <= ClubLayout.SMOKER_REACH else "SMOKING ROOM · someone is on the far bench"
	if zone == "restroom":
		var near := _bathroom.find_nearest_spot(_player.position)
		if not near.is_empty():
			return "E / stand still: drink water · sobers up" if near["kind"] == "water" else "E / stand still: use toilet · sobers up"
		return "RESTROOM · water sinks on the right · toilets in rear stalls"

	var dancer := _guests.find_nearest_dancer(_player.position)
	if not dancer.is_empty():
		if _drink.glasses > 0:
			return "E / click: share your drink · Space: dance"
		return "" if _player.dancing else "E / click / B: dance together · Space: tap beat"
	if zone == "dance floor":
		return ""
	return "WASD: walk · Space: beat · B: dance · E / click: interact · Q: sip · X: stool · M: music · L: lights · H: HUD"
