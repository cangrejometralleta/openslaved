class_name HeartbeatState
extends RefCounted

# Pure HUD heartbeat state: beat window, pulse scale, smooth combo growth/deflation, and hit/miss envelopes.

const SPARK_DURATION := 0.36
const GLOW_DURATION := 0.68
const MISS_DURATION := 0.56
const MISS_GLOW_QUENCH := 0.82
const SIZE_PER_TIER := 0.30
const IDLE_PULSE_SCALE := 0.07
const DANCE_PULSE_SCALE := 0.18
const BASE_SIGNAL := 0.35
const PULSE_SIGNAL := 0.65


static func read_miss_factor(rhythm: RhythmState, elapsed: float) -> float:
	if rhythm.last_miss_time <= RhythmState.UNSET_TIME * 0.5 or rhythm.last_miss_time <= rhythm.last_hit_time:
		return 0.0
	var dt_miss := elapsed - rhythm.last_miss_time
	if dt_miss < 0.0:
		return 0.0
	return 1.0 - clampf(dt_miss / MISS_DURATION, 0.0, 1.0)


static func read_hit_glow(rhythm: RhythmState, elapsed: float) -> float:
	var dt_hit := elapsed - rhythm.last_hit_time
	if dt_hit < 0.0:
		return 0.0
	var glow := 1.0 - clampf(dt_hit / GLOW_DURATION, 0.0, 1.0)
	var miss := read_miss_factor(rhythm, elapsed)
	return glow * (1.0 - miss * MISS_GLOW_QUENCH)


static func read_view(frame: AudioFrame, rhythm: RhythmState, elapsed: float, dancing: bool) -> Dictionary:
	var ready := (not frame.external_active) or frame.ready
	var adjusted_beat := rhythm.read_adjusted_phase(frame.beat, frame.external_active)
	var distance := absf(adjusted_beat - roundf(adjusted_beat))
	var error_seconds := distance * RhythmRules.SECONDS_PER_MINUTE / maxf(frame.bpm, 1.0)
	var on_beat := ready and error_seconds <= rhythm.read_hit_window(frame.external_active)
	var pulse := AudioFrame.measure_beat_pulse(frame.beat) if ready else 0.0

	var multiplier := rhythm.read_multiplier()
	var display_tier := rhythm.read_display_tier(elapsed)
	var deflating := clampf((display_tier - float(multiplier)) / float(RhythmRules.MAX_MULTIPLIER - 1), 0.0, 1.0)
	var pulse_gain := DANCE_PULSE_SCALE if dancing else IDLE_PULSE_SCALE
	var dt_hit := elapsed - rhythm.last_hit_time
	var miss := read_miss_factor(rhythm, elapsed)
	var spark := (1.0 - clampf(dt_hit / SPARK_DURATION, 0.0, 1.0)) * (1.0 - miss) if dt_hit >= 0.0 else 0.0
	var hit_glow := read_hit_glow(rhythm, elapsed)
	var caption := ("Space · x%d" % multiplier) if ready else "SYNC..."

	return {
		"ready": ready,
		"on_beat": on_beat,
		"pulse": pulse,
		"beat": frame.beat,
		"multiplier": multiplier,
		"size_scale": 1.0 + (display_tier - 1.0) * SIZE_PER_TIER,
		"pulse_scale": 1.0 + pulse * pulse_gain,
		"signal_alpha": BASE_SIGNAL + pulse * PULSE_SIGNAL,
		"spark": spark,
		"hit_glow": hit_glow,
		"miss": miss,
		"deflating": deflating,
		"caption": caption,
	}
