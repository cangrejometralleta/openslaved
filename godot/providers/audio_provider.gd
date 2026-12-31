class_name AudioProvider
extends RefCounted

# Isolates browser Web Audio, tab-audio, and delayed tab-video projection behind pure Godot types.

var _beat_count := 0.0
var _bridge_ready := false
var _video_image := Image.new()
var _video_texture: ImageTexture
var _has_video := false


func connect_audio_bridge() -> void:
	if not OS.has_feature("web"):
		return
	var present = JavaScriptBridge.eval("typeof window.openSlavedBridge === 'object'", true)
	_bridge_ready = bool(present)


func start_club_audio() -> void:
	_beat_count = 0.0
	if _bridge_ready:
		JavaScriptBridge.eval("window.openSlavedBridge.start()", true)


func open_music_source() -> void:
	if _bridge_ready:
		JavaScriptBridge.eval("window.openSlavedBridge.openMusicSource()", true)


func resonate_audio() -> void:
	if _bridge_ready:
		JavaScriptBridge.eval("window.openSlavedBridge.resonate()", true)


func update_room_distance(distance: float) -> void:
	if _bridge_ready:
		var clamped := clampf(distance, 0.0, 1.0)
		JavaScriptBridge.eval("window.openSlavedBridge.setRoomDistance(%f)" % clamped, true)


func update_synth_dynamics(energy: float, tipsiness: float) -> void:
	if _bridge_ready:
		var e := clampf(energy, 0.0, 1.0)
		var t := clampf(tipsiness, 0.0, 1.0)
		JavaScriptBridge.eval("window.openSlavedBridge.setDynamics(%f, %f)" % [e, t], true)


func set_hud_visible(visible: bool) -> void:
	if _bridge_ready:
		var flag := "true" if visible else "false"
		JavaScriptBridge.eval("window.openSlavedBridge.setHudVisible(%s)" % flag, true)


func read_audio_frame(dt: float) -> AudioFrame:
	_beat_count += dt * RhythmRules.DEFAULT_BPM / RhythmRules.SECONDS_PER_MINUTE
	if not _bridge_ready:
		return AudioFrame.build_internal_frame(_beat_count)

	var raw = JavaScriptBridge.eval("JSON.stringify(window.openSlavedBridge.readFrame())", true)
	return parse_wire_frame(str(raw))


func poll_projection_video() -> Texture2D:
	if not _bridge_ready:
		return null

	var encoded := str(JavaScriptBridge.eval("window.openSlavedBridge.readVideoJpeg()", true))
	if encoded.is_empty():
		_has_video = false
		return null
	if encoded == "SAME":
		return _video_texture if _has_video else null

	return decode_video_jpeg(encoded)


func decode_video_jpeg(encoded: String) -> Texture2D:
	var bytes := Marshalls.base64_to_raw(encoded)
	if bytes.is_empty() or _video_image.load_jpg_from_buffer(bytes) != OK:
		return _video_texture if _has_video else null

	if _video_texture == null or _video_texture.get_size() != Vector2(_video_image.get_size()):
		_video_texture = ImageTexture.create_from_image(_video_image)
	else:
		_video_texture.update(_video_image)
	_has_video = true
	return _video_texture


func parse_wire_frame(payload: String) -> AudioFrame:
	var parsed = JSON.parse_string(payload)
	if typeof(parsed) != TYPE_DICTIONARY:
		return AudioFrame.build_internal_frame(_beat_count)

	var frame := AudioFrame.new()
	frame.external_active = bool(parsed.get("externalActive", false))
	frame.ready = bool(parsed.get("ready", true))
	frame.onset = bool(parsed.get("onset", false))
	frame.bpm = float(parsed.get("bpm", RhythmRules.DEFAULT_BPM))
	frame.beat = float(parsed.get("beat", _beat_count))
	frame.energy = float(parsed.get("energy", 0.0))
	frame.pulse = float(parsed.get("pulse", AudioFrame.measure_beat_pulse(frame.beat)))
	frame.melody = float(parsed.get("melody", 0.0))
	_beat_count = frame.beat
	return frame
