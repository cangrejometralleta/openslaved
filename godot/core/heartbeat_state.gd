class_name HeartbeatState
extends RefCounted

# Pure HUD heartbeat state: beat window, pulse scale, combo growth, and hit sparks.

const SPARK_DURATION := 0.36
const GLOW_DURATION := 0.68
const SIZE_PER_TIER := 0.30
const IDLE_PULSE_SCALE := 0.07
const DANCE_PULSE_SCALE := 0.18
const BASE_SIGNAL := 0.35
const PULSE_SIGNAL := 0.65


static func read_view(frame: AudioFrame, rhythm: RhythmState, elapsed: float, dancing: bool) -> Dictionary:
	var ready := (not frame.external_active) or frame.ready
	var distance := absf(frame.beat - roundf(frame.beat))
	var error_seconds := distance * RhythmRules.SECONDS_PER_MINUTE / maxf(frame.bpm, 1.0)
	var on_beat := ready and error_seconds <= RhythmRules.HIT_WINDOW_SECONDS
	var pulse := AudioFrame.measure_beat_pulse(frame.beat) if ready else 0.0

	var multiplier := rhythm.read_multiplier()
	var pulse_gain := DANCE_PULSE_SCALE if dancing else IDLE_PULSE_SCALE
	var dt_hit := elapsed - rhythm.last_hit_time
	var spark := 1.0 - clampf(dt_hit / SPARK_DURATION, 0.0, 1.0)
	var hit_glow := 1.0 - clampf(dt_hit / GLOW_DURATION, 0.0, 1.0)
	var caption := ("Space · x%d" % multiplier) if ready else "SYNC..."

	return {
		"ready": ready,
		"on_beat": on_beat,
		"pulse": pulse,
		"beat": frame.beat,
		"multiplier": multiplier,
		"size_scale": 1.0 + float(multiplier - 1) * SIZE_PER_TIER,
		"pulse_scale": 1.0 + pulse * pulse_gain,
		"signal_alpha": BASE_SIGNAL + pulse * PULSE_SIGNAL,
		"spark": spark,
		"hit_glow": hit_glow,
		"caption": caption,
	}
