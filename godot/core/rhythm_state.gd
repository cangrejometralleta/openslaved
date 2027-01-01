class_name RhythmState
extends RefCounted

# Pure rhythm scoring, combo multiplier, smooth beat-loss deflation, and energy decay.

const UNSET_BEAT := -1000000
const UNSET_TIME := -1000000.0
const BASE_DEFLATE_SECONDS := 0.55
const TIER_DEFLATE_SECONDS := 0.32
const BIAS_ADAPT_RATE := 0.30
const MAX_PHASE_BIAS := 0.32

var combo := 0
var energy := 0.0
var last_beat := UNSET_BEAT
var last_hit_time := UNSET_TIME
var last_miss_time := UNSET_TIME
var last_break_time := UNSET_TIME
var break_from_tier := 1.0
var external_phase_bias := 0.0


func reset_rhythm_state() -> void:
	combo = 0
	energy = 0.0
	last_beat = UNSET_BEAT
	last_hit_time = UNSET_TIME
	last_miss_time = UNSET_TIME
	last_break_time = UNSET_TIME
	break_from_tier = 1.0
	external_phase_bias = 0.0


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


func decay_energy(elapsed: float, dt: float, external: bool = false) -> void:
	if not external:
		external_phase_bias = 0.0
	var delay := RhythmRules.EXTERNAL_DECAY_DELAY if external else RhythmRules.ENERGY_DECAY_DELAY
	if elapsed - last_hit_time <= delay:
		return
	if combo > 0:
		begin_tier_deflation(elapsed)
		combo = 0
	energy = maxf(0.0, energy - dt * RhythmRules.ENERGY_DECAY_RATE)


func read_adjusted_phase(phase: float, external: bool) -> float:
	return (phase - external_phase_bias) if external else phase


func read_hit_window(external: bool) -> float:
	return RhythmRules.EXTERNAL_HIT_WINDOW_SECONDS if external else RhythmRules.HIT_WINDOW_SECONDS


func tap_beat(phase: float, bpm: float, elapsed: float, external: bool = false) -> Dictionary:
	var safe_bpm := maxf(bpm, 1.0)
	var use_half_grid := external and safe_bpm <= RhythmRules.EXTERNAL_HALF_BEAT_MAX_BPM
	var grid_scale := 2 if use_half_grid else 1
	var adjusted := read_adjusted_phase(phase, external)
	var nearest_slot := int(roundf(adjusted * float(grid_scale)))
	var nearest_beat := float(nearest_slot) / float(grid_scale)
	if nearest_slot == last_beat:
		return {"status": "duplicate", "beat": nearest_slot, "multiplier": read_multiplier()}

	var is_half_beat := use_half_grid and (absi(nearest_slot) % 2 == 1)
	var window := RhythmRules.EXTERNAL_HALF_BEAT_WINDOW_SECONDS if is_half_beat else read_hit_window(external)
	var error_seconds := absf(adjusted - nearest_beat) * RhythmRules.SECONDS_PER_MINUTE / safe_bpm
	if error_seconds <= window:
		if external and not is_half_beat:
			var raw_offset := phase - nearest_beat
			var target_bias := clampf(raw_offset, -MAX_PHASE_BIAS, MAX_PHASE_BIAS)
			external_phase_bias = lerpf(external_phase_bias, target_bias, BIAS_ADAPT_RATE)
		var max_step := (RhythmRules.EXTERNAL_MAX_BEAT_STEP * grid_scale) if external else 1
		return record_hit(nearest_slot, elapsed, max_step)

	return record_miss(adjusted, nearest_beat, nearest_slot, elapsed)


func record_hit(beat_slot: int, elapsed: float, max_step: int = 1) -> Dictionary:
	if last_beat != UNSET_BEAT and (beat_slot - last_beat > max_step or beat_slot < last_beat):
		begin_tier_deflation(elapsed)
		combo = 0
	last_beat = beat_slot
	combo += 1
	energy = minf(1.0, energy + RhythmRules.ENERGY_GAIN)
	last_hit_time = elapsed
	return {"status": "hit", "beat": beat_slot, "multiplier": read_multiplier()}


func record_miss(adjusted: float, nearest_beat: float, beat_slot: int, elapsed: float = UNSET_TIME) -> Dictionary:
	if elapsed > UNSET_TIME * 0.5:
		begin_tier_deflation(elapsed)
		last_miss_time = elapsed
	combo = 0
	energy = maxf(0.0, energy - RhythmRules.ENERGY_PENALTY)
	var label := "early" if adjusted < nearest_beat else "late"
	return {"status": label, "beat": beat_slot, "multiplier": 1}
