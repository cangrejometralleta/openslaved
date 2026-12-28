class_name ClubEffects
extends Node3D

# Synchronizes Slave of God risograph chords across world walls, floor grid, ceiling, screen, and bleed pass.

const FLOOR_SHADER := preload("res://shaders/floor_ripples.gdshader")
const CEILING_SHADER := preload("res://shaders/ceiling_dots.gdshader")
const WALL_SHADER := preload("res://shaders/wall_rings.gdshader")
const SCREEN_SHADER := preload("res://shaders/club_screen.gdshader")
const SCREEN_MASK_SHADER := preload("res://shaders/screen_mask.gdshader")
const STROBE_SHADER := preload("res://shaders/strobe_pass.gdshader")
const BEAM_SHADER := preload("res://shaders/light_beam.gdshader")

const SCREEN_CENTRE := Vector3(3.2, 2.38, -23.77)
const SCREEN_SIZE := Vector2(7.68, 4.32)
# Fits the whole eye above the DJ booth, which hides the lower quarter of the main screen.
const MAIN_EYE_SIZE := 0.775
const MAIN_EYE_LIFT := 0.109
# Pupils of the main and restroom eyes, and the rooms each one is seen from.
const EYE_CENTRES: Array[Vector3] = [Vector3(2.91, 3.17, -23.77), Vector3(-5.19, 2.76, -31.88)]
const EYE_ZONES := [["dance floor", "bar"], ["restroom"]]
const EYE_REACH: Array[float] = [2.16, 1.08] # Half the height of each screen.

const BEAM_COUNT := 6
const BEAM_LENGTH := 8.5
const BEAM_HUB := Vector3(1.2, 4.3, -13.0)
const BEAM_DIP := 0.08
const BEAM_TURN_PER_BEAT := 0.14

var world_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _ceiling_mat: ShaderMaterial
var _wall_mat: ShaderMaterial
var _screen_mats: Array[ShaderMaterial] = [] # Main screen first, then the restroom.
var _eye_blinks: Array[EyeBlink] = [EyeBlink.new(), EyeBlink.new()]
var _strobe_mat: ShaderMaterial
var _beam_pivot: Node3D
var _beam_mats: Array[ShaderMaterial] = []
var _melody_smooth := 0.0
var _video_cropped := false


func _ready() -> void:
	build_floor_grid()
	build_ceiling_matrix()
	build_wall_panels()
	build_framed_screens()
	build_light_beams()
	build_strobe_layer()


func build_floor_grid() -> void:
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = FLOOR_SHADER
	var plane := PlaneMesh.new()
	plane.size = Vector2(19.9, 23.8)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.position = Vector3(0.0, 0.016, -12.0)
	mesh.material_override = _floor_mat
	add_child(mesh)


func build_ceiling_matrix() -> void:
	_ceiling_mat = ShaderMaterial.new()
	_ceiling_mat.shader = CEILING_SHADER
	add_quad_panel(Vector3(0.0, 4.48, -13.0), Vector2(18.5, 22.0), Vector3(PI * 0.5, 0.0, 0.0), _ceiling_mat)


func build_wall_panels() -> void:
	_wall_mat = ShaderMaterial.new()
	_wall_mat.shader = WALL_SHADER
	var specs := [
		{"pos": Vector3(-9.95, 2.3, -16.0), "size": Vector2(31.9, 4.45), "rot": Vector3(0.0, PI * 0.5, 0.0)},
		{"pos": Vector3(9.95, 2.3, -3.5), "size": Vector2(6.9, 4.45), "rot": Vector3(0.0, -PI * 0.5, 0.0)},
		{"pos": Vector3(9.95, 2.3, -21.0), "size": Vector2(21.9, 4.45), "rot": Vector3(0.0, -PI * 0.5, 0.0)},
	]
	for spec: Dictionary in specs:
		add_quad_panel(spec["pos"], spec["size"], spec["rot"], _wall_mat)


func build_framed_screens() -> void:
	var mask := ShaderMaterial.new()
	mask.shader = SCREEN_MASK_SHADER
	for idx in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = SCREEN_SHADER
		mat.next_pass = mask
		_screen_mats.append(mat)
	set_screen_parameter("ink_col", Palette.SCREEN_INK)
	_screen_mats[0].set_shader_parameter("eye_size", MAIN_EYE_SIZE)
	_screen_mats[0].set_shader_parameter("eye_lift", MAIN_EYE_LIFT)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame_mat.albedo_color = Palette.SCREEN_FRAME
	frame_mat.next_pass = mask

	var frame_box := BoxMesh.new()
	frame_box.size = Vector3(8.2, 4.75, 0.08)
	var frame := MeshInstance3D.new()
	frame.mesh = frame_box
	frame.position = Vector3(3.2, 2.38, -23.84)
	frame.material_override = frame_mat
	add_child(frame)

	add_quad_panel(SCREEN_CENTRE, SCREEN_SIZE, Vector3.ZERO, _screen_mats[0])
	add_quad_panel(Vector3(-5.0, 2.55, -31.88), Vector2(3.84, 2.16), Vector3.ZERO, _screen_mats[1])


func set_screen_parameter(param: StringName, value: Variant) -> void:
	for mat in _screen_mats:
		mat.set_shader_parameter(param, value)


func build_light_beams() -> void:
	_beam_pivot = Node3D.new()
	_beam_pivot.position = BEAM_HUB
	add_child(_beam_pivot)

	for idx in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = BEAM_SHADER
		mat.set_shader_parameter("beam_length", BEAM_LENGTH)
		mat.set_shader_parameter("screen_centre", SCREEN_CENTRE)
		mat.set_shader_parameter("screen_size", SCREEN_SIZE)
		_beam_mats.append(mat)

	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.55
	cone.height = BEAM_LENGTH
	cone.cap_top = false
	cone.cap_bottom = false

	for idx in range(BEAM_COUNT):
		var arm := Node3D.new()
		arm.rotation.y = float(idx) * TAU / float(BEAM_COUNT)
		_beam_pivot.add_child(arm)

		# Lay the cone along the arm with its narrow end at the hub, dipping slightly outward.
		var mesh := MeshInstance3D.new()
		mesh.mesh = cone
		mesh.rotation.x = PI * 0.5 - BEAM_DIP
		mesh.position = Vector3(0.0, -sin(BEAM_DIP), -cos(BEAM_DIP)) * BEAM_LENGTH * 0.5
		mesh.material_override = _beam_mats[idx % 2]
		arm.add_child(mesh)


func build_strobe_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	get_viewport().transparent_bg = true # Keeps the alpha channel that carries the screen mask.

	_strobe_mat = ShaderMaterial.new()
	_strobe_mat.shader = STROBE_SHADER
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _strobe_mat
	layer.add_child(rect)


func add_quad_panel(pos: Vector3, size: Vector2, rot: Vector3, mat: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.position = pos
	mesh.rotation = rot
	mesh.material_override = mat
	add_child(mesh)


func select_active_chord(beat: float, gentle_mode: bool) -> Array:
	if gentle_mode:
		return Palette.GENTLE_CHORD
	var idx := posmod(int(floor(maxf(0.0, beat * 0.5))), Palette.CHORD_PHRASE.size())
	var slot: int = Palette.CHORD_PHRASE[idx]
	return Palette.RISO_CHORDS[slot]


func update_club_effects(
	dt: float,
	beat: float,
	pulse: float,
	melody: float,
	energy: float,
	player_pos: Vector3,
	room_distance: float,
	tipsiness: float,
	gentle_mode: bool,
	chord: Array
) -> void:
	_melody_smooth += (melody - _melody_smooth) * (1.0 - exp(-dt * 16.0))
	var gentle_val := 1.0 if gentle_mode else 0.0
	var phase := 0.0 if gentle_mode else beat

	var paper: Color = chord[0]
	var ink: Color = chord[1]
	var grid_col: Color = chord[2]
	var bleed: Color = chord[4]
	var pop: Color = chord[5]

	apply_world_and_floor(paper, ink, grid_col, bleed, pop, phase, pulse, energy, gentle_val)
	apply_walls_and_screen(paper, bleed, pop, phase, gentle_val)
	update_beams_and_strobe(paper, ink, bleed, pop, beat, pulse, energy, player_pos, room_distance, tipsiness, gentle_mode)


func apply_world_and_floor(
	paper: Color,
	ink: Color,
	grid_col: Color,
	bleed: Color,
	pop: Color,
	phase: float,
	pulse: float,
	energy: float,
	gentle_val: float
) -> void:
	if world_mat != null:
		world_mat.set_shader_parameter("paper_col", paper)
		world_mat.set_shader_parameter("ink_col", ink)
		world_mat.set_shader_parameter("bleed_col", bleed)
		world_mat.set_shader_parameter("pop_col", pop)
		world_mat.set_shader_parameter("phase", phase)
		world_mat.set_shader_parameter("melody", _melody_smooth)
		world_mat.set_shader_parameter("pulse", pulse)
		world_mat.set_shader_parameter("gentle", gentle_val)

	_floor_mat.set_shader_parameter("paper_col", paper)
	_floor_mat.set_shader_parameter("grid_col", grid_col)
	_floor_mat.set_shader_parameter("pop_col", pop)
	_floor_mat.set_shader_parameter("bleed_col", bleed)
	_floor_mat.set_shader_parameter("phase", phase)
	_floor_mat.set_shader_parameter("pulse", pulse)
	_floor_mat.set_shader_parameter("energy", energy)
	_floor_mat.set_shader_parameter("gentle", gentle_val)


func apply_walls_and_screen(paper: Color, bleed: Color, pop: Color, phase: float, gentle_val: float) -> void:
	_ceiling_mat.set_shader_parameter("phase", phase)
	_ceiling_mat.set_shader_parameter("melody", _melody_smooth)
	_ceiling_mat.set_shader_parameter("gentle", gentle_val)

	_wall_mat.set_shader_parameter("bleed_col", bleed)
	_wall_mat.set_shader_parameter("pop_col", pop)
	_wall_mat.set_shader_parameter("paper_col", paper)
	_wall_mat.set_shader_parameter("phase", phase)
	_wall_mat.set_shader_parameter("melody", _melody_smooth)
	_wall_mat.set_shader_parameter("gentle", gentle_val)

	set_screen_parameter("gentle", gentle_val)


# Lets the idle eye the player is looking at blink now and then.
func update_idle_eyes(dt: float, camera: Camera3D, zone: String, video_shown: bool) -> void:
	var from := camera.global_position
	var forward := -camera.global_basis.z
	for i in _screen_mats.size():
		var watched: bool = not video_shown and zone in EYE_ZONES[i] and EyeBlink.is_looking_at(EYE_CENTRES[i], EYE_REACH[i], from, forward)
		_screen_mats[i].set_shader_parameter("blink", _eye_blinks[i].step_blink(dt, watched, randf()))


func set_projection_video(video_tex: Texture2D) -> void:
	var active := 1.0 if video_tex != null else 0.0
	set_screen_parameter("has_video", active)
	if video_tex != null:
		set_screen_parameter("video_tex", video_tex)


func toggle_video_crop() -> bool:
	_video_cropped = not _video_cropped
	set_screen_parameter("crop_ui", 1.0 if _video_cropped else 0.0)
	return _video_cropped


func update_beams_and_strobe(
	paper: Color,
	ink: Color,
	bleed: Color,
	pop: Color,
	beat: float,
	pulse: float,
	energy: float,
	player_pos: Vector3,
	room_distance: float,
	tipsiness: float,
	gentle_mode: bool
) -> void:
	_beam_pivot.visible = not gentle_mode
	_beam_pivot.rotation.y = fmod(beat * BEAM_TURN_PER_BEAT, TAU)
	for idx in range(_beam_mats.size()):
		_beam_mats[idx].set_shader_parameter("beam_col", bleed if idx == 0 else pop)
		_beam_mats[idx].set_shader_parameter("strength", 0.85 + pulse * 0.15)

	var past_turn := player_pos.z > 0.0 and player_pos.z < ClubLayout.ENTRANCE_TURN_Z
	var intense := (not gentle_mode) and (past_turn or room_distance < 0.7)
	var strength := (0.72 + minf(1.0, energy) * 0.24) if intense else 0.0
	var blur := tipsiness * (0.2 if gentle_mode else 1.0)

	_strobe_mat.set_shader_parameter("ink", ink)
	_strobe_mat.set_shader_parameter("bleed", bleed)
	_strobe_mat.set_shader_parameter("pop", pop)
	_strobe_mat.set_shader_parameter("paper", paper)
	_strobe_mat.set_shader_parameter("strength", strength)
	_strobe_mat.set_shader_parameter("pulse", pulse if intense else 0.0)
	_strobe_mat.set_shader_parameter("phase", beat)
	_strobe_mat.set_shader_parameter("blur_amount", blur)
