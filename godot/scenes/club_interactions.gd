class_name ClubInteractions
extends Node3D

# Renders rising 3D smoke puffs, restroom water/toilet droplets, and low-poly floating dance hearts.

var _puffs: Array[Dictionary] = []
var _drops: Array[MeshInstance3D] = []
var _hearts: Array[Dictionary] = []
var _next_heart_at := 0.0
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
	var colors := [Palette.ACCENT_PINK, Palette.ACCENT_AMBER, Palette.ACCENT_MINT, Palette.ACCENT_CREAM]
	var prism := PrismMesh.new()
	prism.size = Vector3(0.22, 0.20, 0.06)
	for idx in range(6):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = colors[idx % colors.size()]

		var holder := Node3D.new()
		holder.visible = false
		add_child(holder)

		var tip := GuestMesh.add_part(holder, prism, Vector3.ZERO, mat)
		tip.rotation.z = PI
		_hearts.append({"node": holder, "mat": mat, "born": -100.0, "origin": Vector3.ZERO})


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
	pulse: float,
	bath_state: Dictionary,
	player_pos: Vector3,
	partner: Dictionary
) -> void:
	step_smoke_puffs(dt, elapsed)
	step_bathroom_stream(elapsed, bath_state, player_pos)
	step_dance_hearts(elapsed, pulse, partner)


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


func step_dance_hearts(elapsed: float, pulse: float, partner: Dictionary) -> void:
	if not partner.is_empty() and elapsed >= _next_heart_at:
		_next_heart_at = elapsed + 0.65
		var slot: Dictionary = _hearts[posmod(int(floor(elapsed * 3.0)), _hearts.size())]
		slot["born"] = elapsed
		slot["origin"] = Vector3(float(partner["x"]), 2.25, float(partner["z"]))

	for heart: Dictionary in _hearts:
		var age := (elapsed - float(heart["born"])) / 2.2
		var node: Node3D = heart["node"]
		node.visible = age >= 0.0 and age < 1.0
		if not node.visible:
			continue
		var origin: Vector3 = heart["origin"]
		node.position = origin + Vector3(sin(age * 4.5) * 0.16, age * 0.95 + pulse * 0.08, 0.0)
		node.rotation.y = age * 3.2
		node.scale = Vector3.ONE * (0.85 + pulse * 0.35)
		var mat: StandardMaterial3D = heart["mat"]
		mat.albedo_color.a = sin(age * PI) * 0.92
