class_name ClubBuilder
extends RefCounted

# Builds the club rooms, fixtures, DJ booth, bar props, restroom, smoking room, and signs.

const STRIP_HEIGHT := 0.035
const WORLD_SHADER := preload("res://shaders/world_projection.gdshader")


static func make_world_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WORLD_SHADER
	return mat


static func build_club_geometry(parent: Node3D, world_mat: ShaderMaterial = null) -> void:
	build_main_hall(parent, world_mat)
	build_entrance_hall(parent)
	build_bar_area(parent, world_mat)
	build_dj_booth(parent, world_mat)
	build_smoking_room(parent)
	build_restroom_area(parent)


static func build_main_hall(parent: Node3D, world_mat: ShaderMaterial) -> void:
	add_solid_box(parent, ClubLayout.MAIN_FLOOR_CENTER, ClubLayout.MAIN_FLOOR_SIZE, Palette.FLOOR_DARK)
	add_visual_box(parent, Vector3(0.0, ClubLayout.CEILING_HEIGHT, -16.0), Vector3(20.0, 0.18, 32.0), Palette.CEILING)

	add_projected_solid(parent, Vector3(-10.15, 2.35, -16.0), Vector3(0.3, ClubLayout.WALL_HEIGHT, 32.6), world_mat)
	add_projected_solid(parent, Vector3(10.15, 2.35, -3.425), Vector3(0.3, ClubLayout.WALL_HEIGHT, 7.15), world_mat)
	add_projected_solid(parent, Vector3(10.15, 2.35, -21.15), Vector3(0.3, ClubLayout.WALL_HEIGHT, 22.3), world_mat)
	add_visual_box(parent, Vector3(10.15, 3.85, -8.5), Vector3(0.3, 1.7, 3.0), Palette.WALL_RIGHT)
	add_solid_box(parent, Vector3(0.0, 2.35, -32.15), Vector3(20.0, ClubLayout.WALL_HEIGHT, 0.3), Palette.WALL_REAR)

	add_hall_trims(parent, world_mat)
	add_sign_label(parent, "RESTROOM", Vector3(-5.0, 3.0, -23.75), Palette.ACCENT_MINT, 0.0)
	add_sign_label(parent, "EXIT", Vector3(0.0, 2.7, -0.05), Palette.ACCENT_AMBER, PI)


static func add_hall_trims(parent: Node3D, world_mat: ShaderMaterial) -> void:
	for x in [-9.9, 9.9]:
		add_strip_box(parent, Vector3(x, 0.08, -12.0), Vector2(0.04, 24.0), Palette.ACCENT_MINT)
		add_strip_box(parent, Vector3(x, 3.7, -12.0), Vector2(0.06, 24.0), Palette.ACCENT_CREAM)

	for pillar in [Vector2(-3.0, -10.0), Vector2(6.0, -10.0), Vector2(-3.0, -18.0), Vector2(6.0, -18.0)]:
		add_projected_solid(parent, Vector3(pillar.x, 2.3, pillar.y), Vector3(0.58, 4.6, 0.58), world_mat)
		add_strip_box(parent, Vector3(pillar.x, 1.2, pillar.y), Vector2(0.62, 0.62), Palette.ACCENT_CREAM)
		add_strip_box(parent, Vector3(pillar.x, 3.4, pillar.y), Vector2(0.62, 0.62), Palette.ACCENT_COPPER)

	for depth in [4.0, 8.0, 12.0, 16.0, 20.0]:
		add_visual_box(parent, Vector3(0.0, 4.3, -depth), Vector3(20.0, 0.12, 0.16), Palette.FLOOR_DARK)
		var tone := Palette.ACCENT_CREAM if int(depth) % 8 == 0 else Palette.ACCENT_AMBER
		add_strip_box(parent, Vector3(-1.0, 4.21, -depth), Vector2(2.4, 0.08), tone)


static func build_entrance_hall(parent: Node3D) -> void:
	for x in [-5.7, 5.7]:
		add_solid_box(parent, Vector3(x, 2.35, 0.15), Vector3(8.6, ClubLayout.WALL_HEIGHT, 0.3), Palette.WALL_ENTRANCE)
	add_visual_box(parent, Vector3(0.0, 3.65, 0.15), Vector3(2.8, 2.1, 0.3), Palette.WALL_ENTRANCE)

	add_solid_box(parent, Vector3(0.0, -0.08, 2.5), Vector3(2.8, 0.16, 5.0), Palette.WALL_ENTRANCE)
	add_solid_box(parent, Vector3(2.0, -0.08, 6.7), Vector3(6.8, 0.16, 3.4), Palette.WALL_ENTRANCE)
	add_solid_box(parent, Vector3(2.0, -0.08, 11.35), Vector3(6.8, 0.16, 5.9), Palette.WALL_ENTRANCE)

	for x in [-1.5, 1.5]:
		add_solid_box(parent, Vector3(x, 1.4, 2.5), Vector3(0.2, 2.8, 5.0), Palette.WALL_ENTRANCE)
	add_solid_box(parent, Vector3(3.5, 1.4, 5.1), Vector3(3.8, 2.8, 0.2), Palette.WALL_ENTRANCE)
	add_solid_box(parent, Vector3(0.95, 1.4, ClubLayout.ENTRANCE_TURN_Z), Vector3(5.1, 2.8, 0.2), Palette.WALL_ENTRANCE)
	add_solid_box(parent, Vector3(2.0, 1.4, 14.3), Vector3(7.2, 2.8, 0.2), Palette.WALL_ENTRANCE)
	for x in [-1.5, 5.5]:
		add_solid_box(parent, Vector3(x, 1.4, 9.0), Vector3(0.2, 2.8, 9.4), Palette.WALL_ENTRANCE)

	add_entrance_guides(parent)


static func add_entrance_guides(parent: Node3D) -> void:
	var arches := [Palette.ACCENT_PINK, Palette.ACCENT_MINT, Palette.ACCENT_CREAM]
	for idx in range(5):
		var z := 0.4 + float(idx) * 1.08
		var tone: Color = arches[idx % arches.size()]
		for x in [-1.37, 1.37]:
			add_visual_box(parent, Vector3(x, 1.32, z), Vector3(0.045, 2.55, 0.055), tone, 0.65)
		add_strip_box(parent, Vector3(0.0, 2.58, z), Vector2(2.76, 0.08), tone)

	add_strip_box(parent, Vector3(2.05, 0.025, 12.35), Vector2(4.8, 0.07), Palette.ACCENT_CREAM)
	add_strip_box(parent, Vector3(4.45, 0.025, 9.33), Vector2(0.07, 6.05), Palette.ACCENT_CREAM)
	add_strip_box(parent, Vector3(2.225, 0.025, 6.3), Vector2(4.45, 0.07), Palette.ACCENT_CREAM)
	add_strip_box(parent, Vector3(0.0, 0.025, 3.15), Vector2(0.07, 6.3), Palette.ACCENT_CREAM)

	add_sign_label(parent, "<- CLUB", Vector3(2.3, 1.65, 5.25), Palette.ACCENT_MINT, 0.0)
	add_sign_label(parent, "<- CLUB", Vector3(5.32, 1.65, 12.35), Palette.ACCENT_MINT, -PI * 0.5)


static func build_bar_area(parent: Node3D, world_mat: ShaderMaterial) -> void:
	add_projected_solid(parent, Vector3(-8.05, 0.54, -8.0), Vector3(1.25, 1.08, 8.0), world_mat)
	add_visual_box(parent, Vector3(-8.05, 1.12, -8.0), Vector3(1.46, 0.12, 8.2), Palette.BAR_TOP, 0.35)
	add_strip_box(parent, Vector3(-7.39, 0.87, -8.0), Vector2(0.04, 8.0), Palette.ACCENT_COPPER)
	add_sign_label(parent, "BAR", Vector3(-8.5, 3.05, -12.4), Palette.ACCENT_AMBER, 0.0)

	add_visual_box(parent, Vector3(-9.83, 1.65, -8.0), Vector3(0.2, 0.1, 7.5), Palette.BAR_SHELF)
	for idx in range(16):
		var height := 0.28 + float(idx % 3) * 0.08
		var tone: Color = Palette.BOTTLE_COLORS[idx % Palette.BOTTLE_COLORS.size()]
		add_cylinder_mesh(parent, Vector3(-9.55, 1.87, -4.7 - float(idx) * 0.44), 0.07, 0.09, height, tone, 0.55)

	for z in [-5.0, -8.0, -11.0]:
		add_solid_box(parent, Vector3(-6.7, 0.315, z), Vector3(0.5, 0.63, 0.5), Palette.STOOL_BASE)
		add_visual_box(parent, Vector3(-6.7, 0.67, z), Vector3(0.65, 0.1, 0.65), Palette.STOOL_SEAT, 0.3)

	for z in [-7.7, -8.3]:
		add_cylinder_mesh(parent, Vector3(-7.65, 1.29, z), 0.075, 0.05, 0.22, Palette.GLASS_TINT, 0.2)
		add_cylinder_mesh(parent, Vector3(-7.65, 1.25, z), 0.065, 0.045, 0.12, Palette.DRINK_LIQUID, 0.45)


static func build_dj_booth(parent: Node3D, world_mat: ShaderMaterial) -> void:
	add_projected_solid(parent, Vector3(3.0, 0.55, -22.0), Vector3(5.0, 1.1, 1.5), world_mat)
	add_visual_box(parent, Vector3(3.0, 1.15, -22.0), Vector3(5.1, 0.1, 1.6), Palette.BOOTH_TOP, 0.35)
	add_strip_box(parent, Vector3(3.0, 0.8, -21.23), Vector2(4.8, 0.04), Palette.ACCENT_AMBER)
	add_visual_box(parent, Vector3(3.0, 0.4, -21.23), Vector3(3.5, 0.6, 0.04), Palette.CLUB_BLACK)
	add_sign_label(parent, "DANCE FLOOR", Vector3(3.0, 0.4, -21.19), Palette.ACCENT_CREAM, 0.0)

	for x in [-0.4, 6.4]:
		add_solid_box(parent, Vector3(x, 1.3, -22.5), Vector3(1.0, 2.6, 1.0), Palette.SPEAKER_CABINET)
		for y in [0.55, 1.45, 2.15]:
			var cone := add_cylinder_mesh(parent, Vector3(x, y, -21.98), 0.31, 0.31, 0.04, Palette.SPEAKER_CONE, 0.0)
			cone.rotation.x = PI * 0.5

	for x in [2.45, 3.0, 3.55]:
		add_visual_box(parent, Vector3(x, 1.23, -22.35), Vector3(0.48, 0.06, 0.5), Palette.DECK_BODY, 0.15)


static func build_smoking_room(parent: Node3D) -> void:
	add_solid_box(parent, Vector3(14.2, -0.08, -9.0), Vector3(8.0, 0.16, 8.0), Palette.WALL_SMOKING)
	add_visual_box(parent, Vector3(14.2, ClubLayout.CEILING_HEIGHT, -9.0), Vector3(8.0, 0.18, 8.0), Palette.CEILING)
	add_solid_box(parent, Vector3(18.3, 2.35, -9.0), Vector3(0.3, ClubLayout.WALL_HEIGHT, 8.3), Palette.WALL_SMOKING)
	add_solid_box(parent, Vector3(14.25, 2.35, -4.85), Vector3(8.4, ClubLayout.WALL_HEIGHT, 0.3), Palette.WALL_SMOKING)
	add_solid_box(parent, Vector3(14.25, 2.35, -13.15), Vector3(8.4, ClubLayout.WALL_HEIGHT, 0.3), Palette.WALL_SMOKING)

	for z: float in [-6.0, -12.0]:
		add_solid_box(parent, Vector3(15.2, 0.25, z), Vector3(4.0, 0.5, 0.7), Palette.WALL_RIGHT)
		var back_z: float = z + (0.3 if z == -6.0 else -0.3)
		add_visual_box(parent, Vector3(15.2, 0.9, back_z), Vector3(4.0, 0.12, 0.9), Palette.WALL_RIGHT)

	add_solid_box(parent, Vector3(16.0, 0.35, -9.0), Vector3(0.9, 0.7, 0.9), Palette.WALL_RIGHT)
	add_cylinder_mesh(parent, Vector3(16.0, 0.74, -9.0), 0.15, 0.12, 0.045, Palette.ASHTRAY_METAL, 0.0)
	add_visual_box(parent, Vector3(15.0, 2.9, -9.0), Vector3(0.3, 0.08, 0.3), Palette.LAMP_SMOKING, 0.35)
	add_sign_label(parent, "SMOKING ROOM", Vector3(9.92, 3.3, -8.5), Palette.LAMP_SMOKING, -PI * 0.5)


static func build_restroom_area(parent: Node3D) -> void:
	add_visual_box(parent, Vector3(0.0, 0.005, -28.05), Vector3(20.0, 0.01, 7.9), Palette.FLOOR_RESTROOM)
	add_strip_box(parent, Vector3(0.0, 4.3, -28.0), Vector2(12.0, 0.13), Palette.ACCENT_MINT)
	add_sign_label(parent, "BREATHE", Vector3(-5.0, 2.7, -31.92), Palette.ACCENT_MINT, 0.0)

	add_projected_or_flat_wall(parent)

	for x in [-1.0, 2.0, 5.0]:
		add_solid_box(parent, Vector3(x, 1.1, -30.1), Vector3(0.12, 2.2, 3.8), Palette.FLOOR_RESTROOM)
		add_strip_box(parent, Vector3(x, 2.21, -30.1), Vector2(0.15, 3.8), Palette.ACCENT_MINT)
		add_visual_box(parent, Vector3(x, 1.1, -28.18), Vector3(0.14, 2.2, 0.04), Palette.ACCENT_PINK, 0.35)

	for x in [0.5, 3.5]:
		add_solid_box(parent, Vector3(x, 0.18, -30.9), Vector3(1.72, 0.36, 0.66), Palette.WALL_ENTRANCE)
		add_visual_box(parent, Vector3(x, 0.43, -30.9), Vector3(1.55, 0.04, 0.52), Palette.TROUGH_WATER, 0.25)
		add_visual_box(parent, Vector3(x, 0.6, -30.59), Vector3(1.72, 0.04, 0.08), Palette.ACCENT_CREAM, 0.65)

	add_solid_box(parent, Vector3(8.8, 0.425, -28.0), Vector3(1.35, 0.85, 4.9), Palette.SINK_COUNTER)
	for z in [-26.5, -28.0, -29.5]:
		add_visual_box(parent, Vector3(8.7, 0.9, z), Vector3(1.16, 0.15, 0.9), Palette.SINK_BASIN)
		add_visual_box(parent, Vector3(9.1, 1.1, z), Vector3(0.08, 0.27, 0.08), Palette.SINK_COUNTER)
		add_visual_box(parent, Vector3(8.35, 1.06, z), Vector3(0.3, 0.08, 0.08), Palette.SINK_COUNTER)

	add_visual_box(parent, Vector3(9.97, 2.0, -28.0), Vector3(0.035, 1.6, 4.8), Palette.MIRROR_METAL, 0.2)
	add_sign_label(parent, "WATER", Vector3(9.9, 3.0, -28.0), Palette.ACCENT_MINT, -PI * 0.5)


static func add_projected_or_flat_wall(parent: Node3D) -> void:
	add_solid_box(parent, Vector3(-8.4, 2.35, -24.0), Vector3(3.2, ClubLayout.WALL_HEIGHT, 0.25), Palette.WALL_RESTROOM)
	add_solid_box(parent, Vector3(3.4, 2.35, -24.0), Vector3(13.2, ClubLayout.WALL_HEIGHT, 0.25), Palette.WALL_RESTROOM)
	add_visual_box(parent, Vector3(-5.0, 3.65, -24.0), Vector3(3.6, 2.1, 0.25), Palette.WALL_RESTROOM)


static func add_projected_solid(parent: Node3D, pos: Vector3, size: Vector3, world_mat: ShaderMaterial) -> StaticBody3D:
	var body := add_solid_box(parent, pos, size, Palette.WALL_LEFT)
	if world_mat != null:
		for child in body.get_children():
			if child is MeshInstance3D:
				child.material_override = world_mat
	return body


static func add_solid_box(parent: Node3D, pos: Vector3, size: Vector3, tone: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.add_child(build_box_mesh(size, tone, 0.0))
	parent.add_child(body)
	return body


static func add_visual_box(parent: Node3D, pos: Vector3, size: Vector3, tone: Color, emission: float = 0.0) -> MeshInstance3D:
	var mesh := build_box_mesh(size, tone, emission)
	mesh.position = pos
	parent.add_child(mesh)
	return mesh


static func add_strip_box(parent: Node3D, pos: Vector3, footprint: Vector2, tone: Color) -> MeshInstance3D:
	var mesh := build_box_mesh(Vector3(footprint.x, STRIP_HEIGHT, footprint.y), tone, 0.95)
	mesh.position = pos
	parent.add_child(mesh)
	return mesh


static func add_cylinder_mesh(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bottom_r: float,
	height: float,
	tone: Color,
	emission: float
) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = 10
	mesh.mesh = cyl
	mesh.position = pos
	mesh.material_override = make_surface_material(tone, emission)
	parent.add_child(mesh)
	return mesh


static func add_sign_label(parent: Node3D, text: String, pos: Vector3, tone: Color, yaw: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.rotation.y = yaw
	label.modulate = tone
	label.font_size = 56
	label.outline_size = 8
	label.outline_modulate = Palette.CLUB_BLACK
	label.pixel_size = 0.008
	label.shaded = false
	parent.add_child(label)
	return label


static func build_box_mesh(size: Vector3, tone: Color, emission: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = make_surface_material(tone, emission)
	return mesh


static func make_surface_material(tone: Color, emission: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tone
	mat.roughness = 0.88
	if tone.a < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = tone
		mat.emission_energy_multiplier = emission
	return mat
