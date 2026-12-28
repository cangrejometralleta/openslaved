class_name GuestMesh
extends RefCounted

# Builds seamless faceted dancers driven by shared Slave of God risograph chord materials.

const DANCER_SHADER := preload("res://shaders/dancer_poster.gdshader")


static func make_chord_materials() -> Dictionary:
	var lead_mat := ShaderMaterial.new()
	lead_mat.shader = DANCER_SHADER

	var foil_mat := ShaderMaterial.new()
	foil_mat.shader = DANCER_SHADER

	var hull_mat := StandardMaterial3D.new()
	hull_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hull_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	hull_mat.albedo_color = Palette.ACCENT_COPPER

	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	burst_mat.albedo_color = Palette.ACCENT_PINK

	return {
		"lead": lead_mat,
		"foil": foil_mat,
		"hull": hull_mat,
		"burst": burst_mat,
	}


static func build_guest_rig(root: Node3D, idx: int, role: String, mats: Dictionary) -> Dictionary:
	var body := Node3D.new()
	body.position.y = 1.02
	root.add_child(body)

	var is_foil := (idx % 5 == 3)
	var body_mat: Material = mats["foil"] if is_foil else mats["lead"]
	var hull_mat: Material = mats["burst"] if is_foil else mats["hull"]
	var show_aura := (role == "dancer" or role == "dj")

	var aura_nodes: Array[Node3D] = []
	build_seamless_torso(body, body_mat, hull_mat, show_aura, aura_nodes)
	var head := build_seamless_head(body, idx, body_mat, hull_mat, show_aura, aura_nodes)

	var left_arm := build_jointed_limb(body, Vector3(-0.23, 0.56, 0.0), 0.33, 0.34, 0.075, 0.10, body_mat, hull_mat, show_aura, aura_nodes)
	var right_arm := build_jointed_limb(body, Vector3(0.23, 0.56, 0.0), 0.33, 0.34, 0.075, 0.10, body_mat, hull_mat, show_aura, aura_nodes)
	var left_leg := build_jointed_limb(body, Vector3(-0.13, -0.08, 0.0), 0.43, 0.45, 0.09, 0.12, body_mat, hull_mat, show_aura, aura_nodes)
	var right_leg := build_jointed_limb(body, Vector3(0.13, -0.08, 0.0), 0.43, 0.45, 0.09, 0.12, body_mat, hull_mat, show_aura, aura_nodes)

	var cup := build_guest_cup(right_arm["elbow"])
	return {
		"body": body,
		"head": head,
		"aura_nodes": aura_nodes,
		"cup": cup,
		"left_arm": left_arm,
		"right_arm": right_arm,
		"left_leg": left_leg,
		"right_leg": right_leg,
	}


static func build_seamless_torso(
	body: Node3D,
	body_mat: Material,
	hull_mat: Material,
	show_aura: bool,
	aura_nodes: Array[Node3D]
) -> void:
	var chest := make_prism_cylinder(0.23, 0.11, 0.64, 5)
	var chest_mesh := add_part_with_hull(body, chest, Vector3(0.0, 0.30, 0.0), body_mat, hull_mat, show_aura, aura_nodes)
	chest_mesh.scale = Vector3(1.10, 1.0, 0.74)

	var waist_joint := make_lowpoly_sphere(0.11)
	add_part(body, waist_joint, Vector3(0.0, -0.01, 0.0), body_mat)

	var pelvis := make_prism_cylinder(0.11, 0.175, 0.22, 5)
	var pelvis_mesh := add_part_with_hull(body, pelvis, Vector3(0.0, -0.08, 0.0), body_mat, hull_mat, show_aura, aura_nodes)
	pelvis_mesh.scale = Vector3(1.05, 1.0, 0.76)


static func build_seamless_head(
	body: Node3D,
	idx: int,
	body_mat: Material,
	hull_mat: Material,
	show_aura: bool,
	aura_nodes: Array[Node3D]
) -> Node3D:
	var neck := make_prism_cylinder(0.065, 0.085, 0.16, 5)
	add_part(body, neck, Vector3(0.0, 0.64, 0.0), body_mat)

	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.70, 0.0)
	body.add_child(pivot)

	var head_gem := make_prism_cylinder(0.09, 0.125, 0.28, 5)
	var head_mesh := add_part_with_hull(pivot, head_gem, Vector3(0.0, 0.13, 0.0), body_mat, hull_mat, show_aura, aura_nodes)
	head_mesh.scale = Vector3(0.90, 1.0, 0.96)

	if show_aura and idx % 2 == 0:
		for side in [-1.0, 0.0, 1.0]:
			var ray := make_prism_cylinder(0.01, 0.08, 0.34, 4)
			var burst := add_part(pivot, ray, Vector3(side * 0.14, 0.26 - absf(side) * 0.04, -0.06), hull_mat)
			burst.rotation.z = -side * 0.55
			aura_nodes.append(burst)

	return pivot


static func build_jointed_limb(
	parent: Node3D,
	origin: Vector3,
	upper_len: float,
	lower_len: float,
	upper_r: float,
	cuff_r: float,
	body_mat: Material,
	hull_mat: Material,
	show_aura: bool,
	aura_nodes: Array[Node3D]
) -> Dictionary:
	var pivot := Node3D.new()
	pivot.position = origin
	parent.add_child(pivot)

	add_part(pivot, make_lowpoly_sphere(upper_r * 1.05), Vector3.ZERO, body_mat)
	var upper := make_prism_cylinder(upper_r, upper_r * 0.88, upper_len, 5)
	add_part_with_hull(pivot, upper, Vector3(0.0, -upper_len * 0.5, 0.0), body_mat, hull_mat, show_aura, aura_nodes)

	var elbow := Node3D.new()
	elbow.position = Vector3(0.0, -upper_len, 0.0)
	pivot.add_child(elbow)

	add_part(elbow, make_lowpoly_sphere(upper_r * 0.95), Vector3.ZERO, body_mat)
	var cuff := make_prism_cylinder(upper_r * 0.92, cuff_r, lower_len, 4)
	var cuff_mesh := add_part_with_hull(elbow, cuff, Vector3(0.0, -lower_len * 0.5, 0.0), body_mat, hull_mat, show_aura, aura_nodes)
	cuff_mesh.rotation.y = PI * 0.25

	return {"pivot": pivot, "elbow": elbow}


static func build_guest_cup(elbow: Node3D) -> MeshInstance3D:
	var cup_shape := make_prism_cylinder(0.07, 0.05, 0.20, 6)
	var cup := add_part(elbow, cup_shape, Vector3(0.0, -0.36, 0.06), make_body_material(Palette.DRINK_LIQUID))
	cup.visible = false
	return cup


static func add_part_with_hull(
	parent: Node3D,
	shape: Mesh,
	pos: Vector3,
	body_mat: Material,
	hull_mat: Material,
	show_aura: bool,
	aura_nodes: Array[Node3D]
) -> MeshInstance3D:
	var mesh := add_part(parent, shape, pos, body_mat)
	if show_aura:
		var hull := MeshInstance3D.new()
		hull.mesh = shape
		hull.scale = Vector3(1.26, 1.09, 1.26)
		hull.material_override = hull_mat
		mesh.add_child(hull)
		aura_nodes.append(hull)
	return mesh


static func add_part(parent: Node3D, shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = mat
	parent.add_child(mesh)
	return mesh


static func make_prism_cylinder(top_r: float, bottom_r: float, height: float, sides: int) -> CylinderMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = sides
	cyl.rings = 1
	return cyl


static func make_lowpoly_sphere(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	return sphere


static func make_body_material(tone: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tone
	return mat
