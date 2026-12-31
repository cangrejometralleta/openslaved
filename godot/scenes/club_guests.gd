class_name ClubGuests
extends Node3D

# Spawns and animates unified risograph-chord dancers, bartender, DJ, bar patrons, and smoker.

const BEAT_POSES := [-1.0, 0.85, -0.65, 1.0, -0.95, 0.7, 1.0, -0.5]
const DANCE_SLOTS := [
	Vector2(-3.8, -5.8), Vector2(-1.4, -6.4), Vector2(1.2, -6.0), Vector2(4.2, -6.5),
	Vector2(7.0, -6.8), Vector2(-4.4, -12.6), Vector2(-1.0, -11.8), Vector2(1.8, -11.2),
	Vector2(4.5, -12.4), Vector2(7.8, -12.0), Vector2(-4.5, -15.4), Vector2(-1.6, -15.0),
	Vector2(0.8, -14.6), Vector2(3.6, -15.6), Vector2(7.4, -15.4), Vector2(-0.8, -18.2),
	Vector2(2.0, -18.0), Vector2(4.4, -18.6), Vector2(7.6, -18.8), Vector2(1.4, -8.8),
	Vector2(3.8, -8.6), Vector2(-1.2, -8.5),
]

var chord_mats: Dictionary = {}
var _guests: Array[Dictionary] = []
var _clock := 0.0


func _ready() -> void:
	chord_mats = GuestMesh.make_chord_materials()
	spawn_all_guests()


func apply_risograph_chord(chord: Array, pulse: float) -> void:
	# chord: [paper, ink, grid_line, dancer, bleed, pop]
	var paper: Color = chord[0]
	var dancer: Color = chord[3]
	var bleed: Color = chord[4]
	var pop: Color = chord[5]

	var lead: ShaderMaterial = chord_mats["lead"]
	lead.set_shader_parameter("primary_col", dancer)
	lead.set_shader_parameter("highlight_col", paper.lightened(0.15))
	lead.set_shader_parameter("shadow_col", bleed)
	lead.set_shader_parameter("pulse", pulse)

	var foil: ShaderMaterial = chord_mats["foil"]
	foil.set_shader_parameter("primary_col", Palette.ACCENT_BLUE if dancer != Palette.ACCENT_PINK else pop)
	foil.set_shader_parameter("highlight_col", pop)
	foil.set_shader_parameter("shadow_col", bleed)
	foil.set_shader_parameter("pulse", pulse)

	var hull: StandardMaterial3D = chord_mats["hull"]
	hull.albedo_color = bleed
	var burst: StandardMaterial3D = chord_mats["burst"]
	burst.albedo_color = pop


func reset_guest_drinks() -> void:
	for guest: Dictionary in _guests:
		guest["drink_until"] = 0.0
		var cup: MeshInstance3D = guest["cup"]
		cup.visible = false


func find_nearest_dancer(player_pos: Vector3) -> Dictionary:
	var best := {}
	var best_dist := ClubLayout.GUEST_INTERACT_REACH
	var flat := Vector2(player_pos.x, player_pos.z)
	for guest: Dictionary in _guests:
		if guest["role"] != "dancer":
			continue
		var dist := flat.distance_to(Vector2(float(guest["x"]), float(guest["z"])))
		if dist < best_dist:
			best_dist = dist
			best = guest
	return best


func give_dancer_drink(guest: Dictionary, elapsed: float) -> String:
	if float(guest["drink_until"]) > elapsed:
		return "still_drinking"
	guest["drink_until"] = elapsed + PlayerRules.GUEST_DRINK_DURATION
	var cup: MeshInstance3D = guest["cup"]
	cup.visible = true
	return "shared"


func spawn_all_guests() -> void:
	for idx in range(DANCE_SLOTS.size()):
		var slot: Vector2 = DANCE_SLOTS[idx]
		add_guest_figure(slot.x, slot.y, idx, "dancer")

	add_guest_figure(-8.85, -9.8, 14, "bartender")
	add_guest_figure(3.0, -23.05, 8, "dj")

	for idx in range(2):
		var z := -5.0 if idx == 0 else -11.0
		var patron := add_guest_figure(-6.7, z, 30 + idx, "seated")
		pose_seated_guest(patron, -PI * 0.5, 0.84)

	var smoker := add_guest_figure(14.4, -11.8, 41, "smoker")
	pose_seated_guest(smoker, 0.0, 0.66)
	attach_smoker_cigarette(smoker)


func add_guest_figure(x: float, z: float, idx: int, role: String) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	add_child(root)
	add_body_collider(root)

	var rig := GuestMesh.build_guest_rig(root, idx, role, chord_mats)
	if role == "dj":
		add_dj_headphones(rig["head"])
		root.scale = Vector3(1.05, 1.12, 0.96)
	else:
		var height := 0.95 + float(idx % 5) * 0.045
		root.scale = Vector3.ONE * height

	root.rotation.y = PI * 0.5 if role == "bartender" else (0.0 if role == "dj" else float(idx) * 2.37)
	var guest := {
		"x": x, "z": z, "index": idx, "role": role,
		"style": idx % 4,
		"drink_until": 0.0,
		"root": root,
		"body": rig["body"], "head": rig["head"],
		"aura_nodes": rig["aura_nodes"], "cup": rig["cup"],
		"left_arm": rig["left_arm"], "right_arm": rig["right_arm"],
		"left_leg": rig["left_leg"], "right_leg": rig["right_leg"],
	}
	_guests.append(guest)
	return guest


func pose_seated_guest(guest: Dictionary, yaw: float, body_y: float) -> void:
	guest["root"].rotation.y = yaw
	guest["body"].position.y = body_y
	for leg in [guest["left_leg"], guest["right_leg"]]:
		leg["pivot"].rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		leg["elbow"].rotation = Vector3(PI * 0.5, 0.0, 0.0)
	for arm in [guest["left_arm"], guest["right_arm"]]:
		arm["pivot"].rotation = Vector3(-0.5, 0.0, 0.0)
		arm["elbow"].rotation = Vector3(-0.8, 0.0, 0.0)


func attach_smoker_cigarette(guest: Dictionary) -> void:
	var elbow: Node3D = guest["right_arm"]["elbow"]
	var cig := Node3D.new()
	cig.position = Vector3(0.0, -0.34, 0.05)
	elbow.add_child(cig)

	var paper := GuestMesh.make_prism_cylinder(0.011, 0.011, 0.12, 6)
	var paper_mesh := GuestMesh.add_part(cig, paper, Vector3(0.0, 0.0, 0.06), GuestMesh.make_body_material(Palette.CIGARETTE_PAPER))
	paper_mesh.rotation.x = PI * 0.5

	var ember := GuestMesh.make_lowpoly_sphere(0.02)
	guest["ember"] = GuestMesh.add_part(cig, ember, Vector3(0.0, 0.0, 0.125), GuestMesh.make_body_material(Palette.CIGARETTE_EMBER))


func add_dj_headphones(head: Node3D) -> void:
	var cup_mat := GuestMesh.make_body_material(Palette.ACCENT_COPPER)
	for x in [-0.13, 0.13]:
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.12, 0.10)
		GuestMesh.add_part(head, box, Vector3(x, 0.13, 0.0), cup_mat)


func add_body_collider(root: Node3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 1.7
	shape.shape = cyl
	shape.position.y = 0.85
	body.add_child(shape)
	root.add_child(body)


func update_all_guests(
	dt: float,
	elapsed: float,
	beat_count: float,
	pulse: float,
	player_pos: Vector3,
	gentle_mode: bool,
	partner_idx: int = -1
) -> void:
	_clock += dt
	for guest: Dictionary in _guests:
		var role: String = guest["role"]
		if role == "dancer":
			var shared := int(guest["index"]) == partner_idx
			animate_freaky_dancer(guest, elapsed, beat_count, pulse, player_pos, gentle_mode, shared)
		elif role == "dj":
			animate_dj(guest, beat_count)
		elif role == "smoker":
			animate_smoker(guest)


func animate_freaky_dancer(
	guest: Dictionary,
	elapsed: float,
	beat_count: float,
	pulse: float,
	player_pos: Vector3,
	gentle_mode: bool,
	shared: bool = false
) -> void:
	var idx: int = guest["index"]
	var cadence := 1.5 if gentle_mode else 2.0
	var step := beat_count * cadence + float(idx % 4) * 0.75
	var frame := int(floor(step))
	var snap_window := 0.38 if gentle_mode else 0.12
	var frac := clampf((step - float(frame)) / snap_window, 0.0, 1.0)
	var blend := frac * frac * (3.0 - 2.0 * frac)

	var p0 := sample_beat_pose(frame, 0, blend)
	var p1 := sample_beat_pose(frame, 2, blend)
	var p2 := sample_beat_pose(frame, 5, blend)

	face_nearby_player(guest, player_pos)
	apply_wide_stance(guest, p0, p1)
	if shared:
		guest["body"].rotation.y += sin(beat_count * TAU * 0.75) * 0.18
	apply_archetype_arms(guest, guest["style"], p0, p1, p2)
	apply_drink_pose(guest, elapsed)
	pulse_hull_aura(guest, pulse, gentle_mode)


func face_nearby_player(guest: Dictionary, player_pos: Vector3) -> void:
	var dx: float = player_pos.x - float(guest["x"])
	var dz: float = player_pos.z - float(guest["z"])
	if Vector2(dx, dz).length() < 6.5:
		var root: Node3D = guest["root"]
		root.rotation.y = lerp_angle(root.rotation.y, atan2(dx, dz), 0.05)


func apply_wide_stance(guest: Dictionary, p0: float, p1: float) -> void:
	var squat := absf(p0) * 0.20
	var body: Node3D = guest["body"]
	body.position = Vector3(p1 * 0.15, 1.02 - squat, 0.0)
	body.rotation = Vector3(p1 * 0.24, p1 * 0.75, p0 * 0.38)
	guest["head"].rotation = Vector3(-0.18 + p0 * 0.34, p1 * 0.48, -p0 * 0.26)

	guest["left_leg"]["pivot"].rotation = Vector3(-0.44 + p0 * 0.58, 0.0, -0.28 - squat * 0.42)
	guest["right_leg"]["pivot"].rotation = Vector3(-0.44 - p0 * 0.58, 0.0, 0.28 + squat * 0.42)
	guest["left_leg"]["elbow"].rotation = Vector3(0.60 + maxf(0.0, -p0) * 0.78, 0.0, 0.0)
	guest["right_leg"]["elbow"].rotation = Vector3(0.60 + maxf(0.0, p0) * 0.78, 0.0, 0.0)


func apply_archetype_arms(guest: Dictionary, style: int, p0: float, p1: float, p2: float) -> void:
	var la: Dictionary = guest["left_arm"]
	var ra: Dictionary = guest["right_arm"]

	if style == 0:
		la["pivot"].rotation = Vector3(-2.3 + p0 * 0.5, 0.0, -0.5 - p1 * 0.32)
		la["elbow"].rotation = Vector3(-0.35 - absf(p1) * 0.35, 0.0, 0.0)
		ra["pivot"].rotation = Vector3(-0.45 - p1 * 0.72, 0.0, 0.58 + p0 * 0.32)
		ra["elbow"].rotation = Vector3(-1.48 + p2 * 0.32, 0.0, 0.0)
	elif style == 1:
		guest["body"].rotation.x = -0.24 + p0 * 0.20
		la["pivot"].rotation = Vector3(-2.65 + p0 * 0.38, 0.0, -0.36 - p1 * 0.42)
		ra["pivot"].rotation = Vector3(-2.65 - p0 * 0.38, 0.0, 0.36 + p1 * 0.42)
		la["elbow"].rotation = Vector3(-0.25 - maxf(0.0, p1) * 0.5, 0.0, 0.0)
		ra["elbow"].rotation = Vector3(-0.25 - maxf(0.0, -p1) * 0.5, 0.0, 0.0)
	elif style == 2:
		guest["body"].rotation.x = 0.45 + p1 * 0.20
		la["pivot"].rotation = Vector3(-1.12 + p0 * 0.88, 0.0, -0.68)
		ra["pivot"].rotation = Vector3(-1.12 - p0 * 0.88, 0.0, 0.68)
		la["elbow"].rotation = Vector3(-1.32 - p1 * 0.4, 0.0, 0.0)
		ra["elbow"].rotation = Vector3(-1.32 + p1 * 0.4, 0.0, 0.0)
	else:
		la["pivot"].rotation = Vector3(-1.55 + p2 * 0.85, 0.32 * p0, -0.88)
		ra["pivot"].rotation = Vector3(-1.55 - p0 * 0.85, -0.32 * p2, 0.88)
		la["elbow"].rotation = Vector3(-1.38, 0.0, -0.32 * p1)
		ra["elbow"].rotation = Vector3(-1.38, 0.0, 0.32 * p1)


func apply_drink_pose(guest: Dictionary, elapsed: float) -> void:
	var drinking := float(guest["drink_until"]) > elapsed
	var cup: MeshInstance3D = guest["cup"]
	cup.visible = drinking
	if drinking:
		guest["right_arm"]["pivot"].rotation = Vector3(-2.15, 0.0, -0.22)
		guest["right_arm"]["elbow"].rotation = Vector3(-1.15, 0.0, 0.0)
		guest["head"].rotation.x = -0.22


func pulse_hull_aura(guest: Dictionary, pulse: float, gentle_mode: bool) -> void:
	var rim := 1.16 if gentle_mode else (1.22 + pulse * 0.22)
	var hull_scale := Vector3(rim, 1.07 + pulse * 0.08, rim)
	var hulls: Array = guest["aura_nodes"]
	for node: Node3D in hulls:
		node.visible = not gentle_mode
		if not gentle_mode:
			node.scale = hull_scale


func animate_dj(guest: Dictionary, beat_count: float) -> void:
	var nod := sin(beat_count * TAU)
	var mix := sin(_clock * 1.4)
	guest["body"].rotation.x = -0.14 + nod * 0.08
	guest["head"].rotation = Vector3(0.22 + nod * 0.18, mix * 0.22, 0.0)
	guest["left_arm"]["pivot"].rotation = Vector3(-0.65, 0.0, -0.18 + mix * 0.12)
	guest["right_arm"]["pivot"].rotation = Vector3(-0.65 + nod * 0.12, 0.0, 0.18)


func animate_smoker(guest: Dictionary) -> void:
	var cycle := fposmod(_clock + 1.5, 7.0)
	var rise := smoothstep(0.0, 0.9, cycle) * (1.0 - smoothstep(2.1, 3.0, cycle))
	guest["right_arm"]["pivot"].rotation = Vector3(-0.5 - rise * 1.6, 0.0, -0.08 - rise * 0.15)
	guest["right_arm"]["elbow"].rotation.x = -0.8 - rise * 0.4
	if guest.has("ember"):
		guest["ember"].scale = Vector3.ONE * (1.0 + rise * 1.3 + sin(_clock * 9.0) * 0.12)


func sample_beat_pose(frame: int, shift: int, blend: float) -> float:
	var cur := posmod(frame + shift, BEAT_POSES.size())
	var prev := posmod(cur - 1, BEAT_POSES.size())
	return lerpf(BEAT_POSES[prev], BEAT_POSES[cur], blend)
