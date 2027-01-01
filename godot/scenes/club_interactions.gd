class_name ClubInteractions
extends Node3D

# Renders rising 3D smoke puffs, restroom water/toilet droplets, and white-grey 3D crystal polyhedron dance hearts.

const HEART_SHADER := preload("res://shaders/dance_heart.gdshader")
const SCREEN_MASK_SHADER := preload("res://shaders/screen_mask.gdshader")
const HEART_SPAWN_HEIGHT := 1.90
const HEART_FORWARD_OFFSET := 0.22
const HEART_RISE := 0.58
const HEART_BASE_SCALE := 0.17

var _puffs: Array[Dictionary] = []
var _drops: Array[MeshInstance3D] = []
var _hearts: Array[Dictionary] = []
var _heart_state := DanceHearts.new()
var _smoker_wisp_tick := -1


func _ready() -> void:
	build_smoke_pool()
	build_bathroom_drops()
	build_heart_pool()


func build_smoke_pool() -> void:
	var shape := GuestMesh.make_lowpoly_sphere(0.06)
	for idx in range(18):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.88, 0.90, 0.84, 0.0)
		var mesh := GuestMesh.add_part(self, shape, Vector3.ZERO, mat)
		mesh.visible = false
		_puffs.append({"mesh": mesh, "mat": mat, "age": 2.0, "life": 1.0, "vel": Vector3.ZERO})


func build_bathroom_drops() -> void:
	var shape := BoxMesh.new()
	shape.size = Vector3(0.045, 0.045, 0.045)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Palette.ACCENT_MINT
	for idx in range(16):
		var mesh := GuestMesh.add_part(self, shape, Vector3.ZERO, mat)
		mesh.visible = false
		_drops.append(mesh)


func build_heart_pool() -> void:
	var crystal := HeartMesh.make_crystal_heart()
	var shard_mesh := HeartMesh.make_octahedron_shard(0.085)
	var mask := ShaderMaterial.new()
	mask.shader = SCREEN_MASK_SHADER

	for idx in range(DanceHearts.POOL_SIZE):
		var mat := ShaderMaterial.new()
		mat.shader = HEART_SHADER
		mat.next_pass = mask

		var holder := Node3D.new()
		holder.visible = false
		add_child(holder)

		GuestMesh.add_part(holder, crystal, Vector3.ZERO, mat)
		var side := 1.0 if idx % 2 == 1 else -1.0
		var shard := GuestMesh.add_part(holder, shard_mesh, Vector3(side * 0.62, 0.48, 0.06), mat)
		shard.rotation = Vector3(0.35, 0.4, -side * 0.45)

		_hearts.append({"node": holder, "mat": mat})


func reset_interactions() -> void:
	_heart_state.reset_hearts()
	for heart: Dictionary in _hearts:
		var node: Node3D = heart["node"]
		node.visible = false


func emit_smoke_burst(origin: Vector3, dir: Vector3, count: int) -> void:
	for idx in range(count):
		var puff: Dictionary = find_free_puff()
		puff["age"] = 0.0
		puff["life"] = 2.0 + float(idx) * 0.3
		puff["vel"] = dir * (0.45 - float(idx) * 0.06) + Vector3(0.0, 0.22 + float(idx) * 0.03, 0.0)
		var mesh: MeshInstance3D = puff["mesh"]
		mesh.position = origin
		mesh.scale = Vector3.ONE * 0.6
		mesh.visible = true


func find_free_puff() -> Dictionary:
	for puff: Dictionary in _puffs:
		if float(puff["age"]) >= float(puff["life"]):
			return puff
	return _puffs[0]


func step_visuals(
	dt: float,
	elapsed: float,
	beat: float,
	pulse: float,
	bath_state: Dictionary,
	player_pos: Vector3,
	partner: Dictionary,
	chord: Array = [],
	hit_glow: float = 0.0
) -> void:
	step_smoke_puffs(dt, elapsed)
	step_bathroom_stream(elapsed, bath_state, player_pos)
	step_dance_hearts(elapsed, beat, pulse, player_pos, partner, chord, hit_glow)


func step_smoke_puffs(dt: float, elapsed: float) -> void:
	var wisp := int(floor(elapsed / 2.2))
	if wisp != _smoker_wisp_tick:
		_smoker_wisp_tick = wisp
		emit_smoke_burst(Vector3(14.4, 1.35, -11.55), Vector3(0.0, 0.05, 0.2), 2)

	for puff: Dictionary in _puffs:
		var age := float(puff["age"]) + dt
		var life := float(puff["life"])
		puff["age"] = age
		var mesh: MeshInstance3D = puff["mesh"]
		if age >= life:
			mesh.visible = false
			continue
		var prog := clampf(age / life, 0.0, 1.0)
		var vel: Vector3 = puff["vel"]
		mesh.position += vel * dt
		mesh.scale = Vector3.ONE * (0.7 + prog * 2.4)
		var mat: StandardMaterial3D = puff["mat"]
		mat.albedo_color.a = 0.28 * (1.0 - prog)


func step_bathroom_stream(elapsed: float, bath_state: Dictionary, player_pos: Vector3) -> void:
	var active := str(bath_state.get("event", "")) == "active"
	if not active:
		for drop: MeshInstance3D in _drops:
			drop.visible = false
		return

	var kind := str(bath_state.get("kind", "water"))
	var spot: Vector3 = bath_state.get("spot", Vector3.ZERO)
	var tone := Palette.ACCENT_MINT if kind == "water" else Color("#e9ff44")
	var start := Vector3(8.35, 1.08, spot.z) if kind == "water" else Vector3(player_pos.x, 0.92, player_pos.z)
	var target := Vector3(8.65, 0.88, spot.z) if kind == "water" else Vector3(spot.x, 0.44, -30.9)

	for idx in range(_drops.size()):
		var drop: MeshInstance3D = _drops[idx]
		drop.visible = true
		var mat: StandardMaterial3D = drop.material_override
		mat.albedo_color = tone
		var t := fposmod(float(idx) / float(_drops.size()) + elapsed * 1.4, 1.0)
		var arc := 4.0 * t * (1.0 - t) * 0.18
		drop.position = start.lerp(target, t) + Vector3(0.0, arc, 0.0)


func step_dance_hearts(
	elapsed: float,
	beat: float,
	pulse: float,
	player_pos: Vector3,
	partner: Dictionary,
	chord: Array,
	hit_glow: float
) -> void:
	var partner_idx := int(partner.get("index", -1))
	var spawn_origin := Vector3.ZERO
	if partner_idx >= 0:
		var base := Vector3(float(partner["x"]), HEART_SPAWN_HEIGHT, float(partner["z"]))
		var toward := Vector3(player_pos.x - base.x, 0.0, player_pos.z - base.z)
		var dir := toward.normalized() if toward.length_squared() > 0.001 else Vector3.BACK
		spawn_origin = base + dir * HEART_FORWARD_OFFSET
	_heart_state.step_hearts(elapsed, partner_idx, spawn_origin)

	var beat_sway := sin(beat * TAU) * 0.045
	for slot in range(DanceHearts.POOL_SIZE):
		var heart: Dictionary = _hearts[slot]
		var node: Node3D = heart["node"]
		node.visible = _heart_state.is_alive(slot, elapsed)
		if not node.visible:
			continue

		var age := _heart_state.read_age(slot, elapsed)
		var origin := _heart_state.read_origin(slot)
		var to_player := Vector3(player_pos.x - origin.x, 0.0, player_pos.z - origin.z)
		var forward := to_player.normalized() if to_player.length_squared() > 0.001 else Vector3.BACK
		var side := Vector3(-forward.z, 0.0, forward.x)
		var lateral := sin(age * 4.0 + float(slot)) * 0.10 + beat_sway
		var envelope := smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.76, 1.0, age))
		var yaw := atan2(forward.x, forward.z) + sin(age * 4.6 + float(slot)) * 0.42

		node.position = origin + side * lateral + Vector3(0.0, age * HEART_RISE + pulse * 0.05, 0.0)
		node.rotation = Vector3(sin(age * 3.2) * 0.16, yaw, sin(age * 3.8 + float(slot)) * 0.12)
		node.scale = Vector3.ONE * (envelope * HEART_BASE_SCALE * (1.0 + pulse * 0.16 + hit_glow * 0.08))
		var mat: ShaderMaterial = heart["mat"]
		mat.set_shader_parameter("pulse", pulse)
		mat.set_shader_parameter("hit_glow", hit_glow)
		mat.set_shader_parameter("phase", beat)
		if chord.size() >= 6:
			var paper := Palette.ACCENT_CREAM if (chord[0] as Color).get_luminance() < 0.15 else (chord[0] as Color)
			mat.set_shader_parameter("paper_col", paper)
			mat.set_shader_parameter("dancer_col", chord[3])
			mat.set_shader_parameter("bleed_col", chord[4])
			mat.set_shader_parameter("pop_col", chord[5])
