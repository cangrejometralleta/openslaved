class_name AudioFrame
extends RefCounted

# Trusted business shape for one audio tick, independent of browser or synth vendors.

var external_active := false
var ready := true
var onset := false
var bpm := RhythmRules.DEFAULT_BPM
var beat := 0.0
var energy := 0.0
var pulse := 0.0
var melody := 0.0


static func build_internal_frame(beat_count: float) -> AudioFrame:
	var frame := AudioFrame.new()
	frame.beat = beat_count
	frame.pulse = measure_beat_pulse(beat_count)
	return frame


static func measure_beat_pulse(beat_count: float) -> float:
	var distance := absf(beat_count - roundf(beat_count))
	var strength := maxf(0.0, 1.0 - distance * 4.0)
	return strength * strength
