class_name ClubLights
extends Node3D

# Manages club room lighting and gentle vs strobe intensity.

var _dance_lights: Array[OmniLight3D] = []


func _ready() -> void:
	build_club_lights()


func build_club_lights() -> void:
	var placements := [
		{"pos": Vector3(-2.0, 3.8, -8.0), "color": Palette.ACCENT_PINK, "range": 14.0},
		{"pos": Vector3(3.5, 3.8, -14.0), "color": Palette.ACCENT_BLUE, "range": 14.0},
		{"pos": Vector3(0.0, 3.8, -20.0), "color": Palette.ACCENT_AMBER, "range": 14.0},
		{"pos": Vector3(1.0, 2.3, 9.0), "color": Palette.ACCENT_CREAM, "range": 10.0},
		{"pos": Vector3(15.0, 2.8, -9.0), "color": Palette.LAMP_SMOKING, "range": 8.0},
		{"pos": Vector3(-5.0, 3.6, -28.0), "color": Palette.ACCENT_MINT, "range": 12.0},
	]
	for item in placements:
		var light := OmniLight3D.new()
		light.position = item["pos"]
		light.light_color = item["color"]
		light.omni_range = item["range"]
		light.light_energy = RhythmRules.GENTLE_LIGHT_ENERGY
		add_child(light)
		_dance_lights.append(light)


func update_club_lights(beat_count: float, rhythm_energy: float, gentle_mode: bool) -> void:
	var flash := ClubZones.is_strobe_flash(beat_count, gentle_mode)
	var target := RhythmRules.GENTLE_LIGHT_ENERGY
	if not gentle_mode:
		var boost := (RhythmRules.STROBE_FLASH_ENERGY + rhythm_energy * 2.0) if flash else 0.0
		target = RhythmRules.STROBE_BASE_ENERGY + boost

	for idx in range(3):
		_dance_lights[idx].light_energy = target
