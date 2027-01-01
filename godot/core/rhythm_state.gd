class_name RhythmState
extends RefCounted

# Pure rhythm scoring, combo multiplier, smooth beat-loss deflation, and energy decay.

const UNSET_BEAT := -1000000
const UNSET_TIME := -1000000.0
const BASE_DEFLATE_SECONDS := 0.55
const TIER_DEFLATE_SECONDS := 0.32

var combo := 0
var energy := 0.0
var last_beat := UNSET_BEAT
var last_hit_time := UNSET_TIME
var last_miss_time := UNSET_TIME
var last_break_time := UNSET_TIME
var break_from_tier := 1.0


func reset_rhythm_state() -> void:
	combo = 0
	energy = 0.0
	last_beat = UNSET_BEAT
	last_hit_time = UNSET_TIME
	last_miss_time = UNSET_TIME
	last_break_time = UNSET_TIME
	break_from_tier = 1.0


func read_multiplier() -> int:
	var tier := int(floorf(float(maxi(0, combo)) / float(RhythmRules.COMBO_STEP)))
	return mini(RhythmRules.MAX_MULTIPLIER, 1 + tier)


func read_display_tier(elapsed: float) -> float:
	var live_tier := float(read_multiplier())
	if last_break_time <= UNSET_TIME * 0.5 or break_from_tier <= live_tier:
		return live_tier
	var span := BASE_DEFLATE_SECONDS + (break_from_tier - 1.0) * TIER_DEFLATE_SECONDS
	var prog := clampf((elapsed - last_break_time) / maxf(span, 0.001), 0.0, 1.0)
	var eased := prog * prog * (3.0 - 2.0 * prog)
	return maxf(live_tier, lerpf(break_from_tier, 1.0, eased))


func begin_tier_deflation(elapsed: float) -> void:
	var current := read_display_tier(elapsed)
	if current <= 1.001:
		return
	break_from_tier = current
	last_break_time = elapsed


func decay_energy(elapsed: float, dt: float) -> void:
	if elapsed - last_hit_time <= RhythmRules.ENERGY_DECAY_DELAY:
		return
	if combo > 0:
		begin_tier_deflation(elapsed)
		combo = 0
	energy = maxf(0.0, energy - dt * RhythmRules.ENERGY_DECAY_RATE)


func tap_beat(phase: float, bpm: float, elapsed: float) -> Dictionary:
	var nearest := int(roundf(phase))
	if nearest == last_beat:
		return {"status": "duplicate", "beat": nearest, "multiplier": read_multiplier()}

	var error_seconds := absf(phase - float(nearest)) * RhythmRules.SECONDS_PER_MINUTE / bpm
	if error_seconds <= RhythmRules.HIT_WINDOW_SECONDS:
		return record_hit(nearest, elapsed)

	return record_miss(phase, nearest, elapsed)


func record_hit(beat: int, elapsed: float) -> Dictionary:
	if last_beat != UNSET_BEAT and beat - last_beat > 1:
		begin_tier_deflation(elapsed)
		combo = 0
	last_beat = beat
	combo += 1
	energy = minf(1.0, energy + RhythmRules.ENERGY_GAIN)
	last_hit_time = elapsed
	return {"status": "hit", "beat": beat, "multiplier": read_multiplier()}


func record_miss(phase: float, nearest: int, elapsed: float = UNSET_TIME) -> Dictionary:
	if elapsed > UNSET_TIME * 0.5:
		begin_tier_deflation(elapsed)
		last_miss_time = elapsed
	combo = 0
	energy = maxf(0.0, energy - RhythmRules.ENERGY_PENALTY)
	var label := "early" if phase < float(nearest) else "late"
	return {"status": label, "beat": nearest, "multiplier": 1}
