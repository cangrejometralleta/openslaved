class_name HeartMesh
extends RefCounted

# Watertight 60-facet chunky 3D heart polyhedron (N64 low-poly crystal style, zero outlines).

const EQUATOR: Array[Vector3] = [
	Vector3(0.00, -0.58, 0.00),
	Vector3(0.34, -0.22, 0.00),
	Vector3(0.56, 0.10, 0.00),
	Vector3(0.46, 0.42, 0.00),
	Vector3(0.20, 0.52, 0.00),
	Vector3(0.00, 0.30, 0.00),
	Vector3(-0.20, 0.52, 0.00),
	Vector3(-0.46, 0.42, 0.00),
	Vector3(-0.56, 0.10, 0.00),
	Vector3(-0.34, -0.22, 0.00),
]

const BEVEL_FRONT: Array[Vector3] = [
	Vector3(0.00, -0.32, 0.24),
	Vector3(0.32, -0.02, 0.24),
	Vector3(0.34, 0.28, 0.23),
	Vector3(0.16, 0.36, 0.22),
	Vector3(0.00, 0.16, 0.20),
	Vector3(-0.16, 0.36, 0.22),
	Vector3(-0.34, 0.28, 0.23),
	Vector3(-0.32, -0.02, 0.24),
]

const APEX_CENTER := Vector3(0.00, -0.08, 0.39)
const APEX_RIGHT := Vector3(0.17, 0.17, 0.37)
const APEX_LEFT := Vector3(-0.17, 0.17, 0.37)

const KEY_DIR := Vector3(-0.46, 0.62, 0.63)
const SIDE_DIR := Vector3(0.76, -0.18, 0.62)
const SPEC_DIR := Vector3(-0.28, 0.52, 0.81)


static func build_polyhedron_faces() -> Array[Dictionary]:
	var e := EQUATOR
	var f := BEVEL_FRONT
	var ac := APEX_CENTER
	var ar := APEX_RIGHT
	var al := APEX_LEFT

	var front_tris: Array = [
		# 18-triangle chunky outer bevel skirt
		[e[0], e[1], f[0]], [e[1], f[1], f[0]],
		[e[1], e[2], f[1]], [e[2], f[2], f[1]],
		[e[2], e[3], f[2]], [e[3], f[3], f[2]],
		[e[3], e[4], f[3]], [e[4], e[5], f[3]],
		[e[5], f[4], f[3]], [e[5], f[5], f[4]],
		[e[5], e[6], f[5]], [e[6], e[7], f[5]],
		[e[7], f[6], f[5]], [e[7], e[8], f[6]],
		[e[8], f[7], f[6]], [e[8], e[9], f[7]],
		[e[9], f[0], f[7]], [e[9], e[0], f[0]],
		# 12-triangle faceted inner crystal cap
		[ac, f[0], f[1]], [ac, f[1], ar],
		[ar, f[1], f[2]], [ar, f[2], f[3]],
		[ar, f[3], f[4]], [ac, ar, f[4]],
		[ac, f[4], al], [al, f[4], f[5]],
		[al, f[5], f[6]], [al, f[6], f[7]],
		[ac, al, f[7]], [ac, f[7], f[0]],
	]

	var faces: Array[Dictionary] = []
	for tri: Array in front_tris:
		faces.append(orient_face(tri[0], tri[1], tri[2], 1.0))
		faces.append(orient_face(mirror_z(tri[0]), mirror_z(tri[2]), mirror_z(tri[1]), -1.0))
	return faces


static func make_crystal_heart() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for face: Dictionary in build_polyhedron_faces():
		st.add_vertex(face["a"] as Vector3)
		st.add_vertex(face["c"] as Vector3)
		st.add_vertex(face["b"] as Vector3)
	st.generate_normals()
	return st.commit()


static func make_octahedron_shard(radius: float = 0.085) -> ArrayMesh:
	var top := Vector3(0.0, radius * 1.45, 0.0)
	var bot := Vector3(0.0, -radius * 1.45, 0.0)
	var ring: Array[Vector3] = [
		Vector3(radius, 0.0, 0.0),
		Vector3(0.0, 0.0, radius),
		Vector3(-radius, 0.0, 0.0),
		Vector3(0.0, 0.0, -radius),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for idx in range(4):
		var cur := ring[idx]
		var nxt := ring[(idx + 1) % 4]
		emit_godot_tri(st, top, nxt, cur, top + cur + nxt)
		emit_godot_tri(st, bot, cur, nxt, bot + cur + nxt)
	st.generate_normals()
	return st.commit()


static func emit_godot_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_ref: Vector3) -> void:
	if (c - a).cross(b - a).dot(outward_ref) < 0.0:
		var tmp := b
		b = c
		c = tmp
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func mirror_z(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y, -v.z)


# Returns right-handed outward normal `n` (`(b - a).cross(c - a)`) guaranteed to match `z_sign`.
static func orient_face(a: Vector3, b: Vector3, c: Vector3, z_sign: float) -> Dictionary:
	var n := (b - a).cross(c - a).normalized()
	if n.z * z_sign < 0.0:
		var tmp := b
		b = c
		c = tmp
		n = -n
	return {"a": a, "b": b, "c": c, "n": n}


static func read_facet_light(normal: Vector3, pulse: float) -> float:
	var key := maxf(0.0, normal.dot(KEY_DIR.normalized()))
	var side := maxf(0.0, normal.dot(SIDE_DIR.normalized())) * 0.24
	var spec := pow(maxf(0.0, normal.dot(SPEC_DIR.normalized())), 7.0) * (0.34 + pulse * 0.30)
	return clampf(0.16 + key * 0.66 + side + spec, 0.0, 1.0)


# Continuous N64-style flat white-grey polyhedron shading per facet normal (zero outlines).
static func shade_facet(normal: Vector3, pulse: float) -> Color:
	var v := read_facet_light(normal, pulse)
	var shadow := Color(0.20, 0.22, 0.27)
	var mid := Color(0.56, 0.60, 0.67)
	var bright := Color(0.90, 0.92, 0.96)
	var pure := Color(1.0, 1.0, 1.0)
	if v < 0.50:
		return shadow.lerp(mid, v / 0.50)
	if v < 0.84:
		return mid.lerp(bright, (v - 0.50) / 0.34)
	return bright.lerp(pure, (v - 0.84) / 0.16)


# Projects the club's diagonal risograph slabs (world_projection / wall_rings) onto a 3D facet while keeping its 3D shading.
static func shade_chord_facet(
	pos: Vector3,
	normal: Vector3,
	pulse: float,
	beat: float,
	paper_col: Color,
	dancer_col: Color,
	bleed_col: Color,
	pop_col: Color
) -> Color:
	var v := read_facet_light(normal, pulse)
	var slab := sin(pos.x * 3.6 + pos.y * 4.4 + pos.z * 2.2 - floorf(beat * 2.0) * 1.15)
	var stripe := sin(pos.x * 6.4 - pos.y * 7.2 + beat * 2.6)

	var ink := dancer_col
	if slab > 0.04:
		ink = paper_col.lightened(0.08)
	if slab > 0.42 and stripe > -0.12:
		ink = pop_col
	if stripe > 0.48:
		ink = bleed_col

	var shaded := ink.darkened((1.0 - v) * 0.58)
	if v > 0.84:
		shaded = shaded.lerp(Color.WHITE, (v - 0.84) / 0.16 * 0.65)
	return shaded
