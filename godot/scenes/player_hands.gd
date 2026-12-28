class_name PlayerHands
extends Node3D

# First-person held drink glass and smoking-room cigarette attached to the player camera.

var _drink_group: Node3D
var _smoke_group: Node3D
var _ember_mesh: MeshInstance3D


func _ready() -> void:
	build_held_drink()
	build_held_cigarette()


func build_held_drink() -> void:
	_drink_group = Node3D.new()
	_drink_group.visible = false
	add_child(_drink_group)

	var skin := GuestMesh.make_body_material(Palette.ACCENT_MINT)
	var forearm := GuestMesh.make_prism_cylinder(0.05, 0.07, 0.34, 5)
	var arm_mesh := GuestMesh.add_part(_drink_group, forearm, Vector3(0.04, -0.16, 0.08), skin)
	arm_mesh.rotation.x = -0.55

	var glass := GuestMesh.make_prism_cylinder(0.075, 0.055, 0.22, 8)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Palette.GLASS_TINT
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	GuestMesh.add_part(_drink_group, glass, Vector3(0.0, 0.05, 0.0), glass_mat)

	var liquid := GuestMesh.make_prism_cylinder(0.065, 0.048, 0.14, 8)
	GuestMesh.add_part(_drink_group, liquid, Vector3(0.0, 0.02, 0.0), GuestMesh.make_body_material(Palette.DRINK_LIQUID))


func build_held_cigarette() -> void:
	_smoke_group = Node3D.new()
	_smoke_group.visible = false
	add_child(_smoke_group)

	var skin := GuestMesh.make_body_material(Palette.ACCENT_MINT)
	var forearm := GuestMesh.make_prism_cylinder(0.05, 0.07, 0.34, 5)
	var arm_mesh := GuestMesh.add_part(_smoke_group, forearm, Vector3(-0.04, -0.16, 0.08), skin)
	arm_mesh.rotation.x = -0.55

	var paper := GuestMesh.make_prism_cylinder(0.009, 0.009, 0.13, 6)
	var paper_mesh := GuestMesh.add_part(_smoke_group, paper, Vector3(0.02, 0.04, -0.06), GuestMesh.make_body_material(Palette.CIGARETTE_PAPER))
	paper_mesh.rotation.x = PI * 0.5

	var ember := GuestMesh.make_lowpoly_sphere(0.014)
	_ember_mesh = GuestMesh.add_part(_smoke_group, ember, Vector3(0.02, 0.04, -0.13), GuestMesh.make_body_material(Palette.CIGARETTE_EMBER))


func update_held_items(elapsed: float, glasses: int, sipping: bool, drags_left: int, dragging: bool, drag_active: bool) -> void:
	_drink_group.visible = glasses > 0 or sipping
	if _drink_group.visible:
		_drink_group.position = Vector3(0.06, -0.12, -0.26) if sipping else Vector3(0.28, -0.32, -0.48)
		_drink_group.rotation = Vector3(0.65 if sipping else 0.0, 0.0, sin(elapsed * 3.0) * 0.025)

	_smoke_group.visible = drags_left > 0 or drag_active
	if _smoke_group.visible:
		_smoke_group.position = Vector3(-0.07, -0.13, -0.24) if dragging else Vector3(-0.28, -0.32, -0.48)
		_smoke_group.rotation = Vector3(0.5 if dragging else 0.0, -0.3 if dragging else 0.0, -sin(elapsed * 2.6) * 0.025)
		var flare := 2.1 if dragging else (1.0 + sin(elapsed * 8.0) * 0.15)
		_ember_mesh.scale = Vector3.ONE * flare
