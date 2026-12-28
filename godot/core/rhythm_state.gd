class_name RhythmState
extends RefCounted

# Pure rhythm scoring, combo multiplier, and energy decay.

const UNSET_BEAT := -1000000
const UNSET_TIME := -1000000.0

var combo := 0
var energy := 0.0
var last_beat := UNSET_BEAT
var last_hit_time := UNSET_TIME


func reset_rhythm_state() -> void:
	combo = 0
	energy = 0.0
	last_beat = UNSET_BEAT
	last_hit_time = UNSET_TIME


func read_multiplier() -> int:
	var tier := int(floor(float(maxi(0, combo)) / float(RhythmRules.COMBO_STEP)))
	return mini(RhythmRules.MAX_MULTIPLIER, 1 + tier)


func decay_energy(elapsed: float, dt: float) -> void:
	if elapsed - last_hit_time <= RhythmRules.ENERGY_DECAY_DELAY:
		return
	energy = maxf(0.0, energy - dt * RhythmRules.ENERGY_DECAY_RATE)
	combo = 0


func tap_beat(phase: float, bpm: float, elapsed: float) -> Dictionary:
	var nearest := int(round(phase))
	if nearest == last_beat:
		return {"status": "duplicate", "beat": nearest, "multiplier": read_multiplier()}

	var error_seconds := absf(phase - float(nearest)) * RhythmRules.SECONDS_PER_MINUTE / bpm
	if error_seconds <= RhythmRules.HIT_WINDOW_SECONDS:
		return record_hit(nearest, elapsed)

	return record_miss(phase, nearest)


func record_hit(beat: int, elapsed: float) -> Dictionary:
	if last_beat != UNSET_BEAT and beat - last_beat > 1:
		combo = 0
	last_beat = beat
	combo += 1
	energy = minf(1.0, energy + RhythmRules.ENERGY_GAIN)
	last_hit_time = elapsed
	return {"status": "hit", "beat": beat, "multiplier": read_multiplier()}


func record_miss(phase: float, nearest: int) -> Dictionary:
	combo = 0
	energy = maxf(0.0, energy - RhythmRules.ENERGY_PENALTY)
	var label := "early" if phase < float(nearest) else "late"
	return {"status": label, "beat": nearest, "multiplier": 1}
