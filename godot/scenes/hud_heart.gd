class_name HudHeart
extends Control

# Solid 3D white-grey polyhedron heart that lights up with the club's risograph slabs, beams, and bleed on beat hits.

const BASE_SCALE := 48.0
const TIP_GAP := 10.0
const CAMERA_DIST := 2.8
const LABEL_FONT_SIZE := 13
const IDLE_TEXT_COLOR := Color("#a9a497")
const MISS_TEXT_COLOR := Color("#7d7888")
const GROW_SMOOTH_SPEED := 8.5
const DEFLATE_TRACK_SPEED := 14.0
const MISS_BREATH_DIP := 0.055
const MISS_HEAD_SHAKE := 0.36
const MISS_NOD_PITCH := 0.24
const DEFLATE_NOD_PITCH := 0.10
const MISS_SHIVER_PX := 4.2

const SHARD_DIRS: Array[Vector2] = [
	Vector2(-0.84, -0.54),
	Vector2(-0.40, -0.92),
	Vector2(0.00, -1.00),
	Vector2(0.40, -0.92),
	Vector2(0.84, -0.54),
]
const BEAM_ANGLES: Array[float] = [-2.45, -1.85, -1.28, -0.68, -2.92, -0.22]

var _faces: Array[Dictionary] = []
var _label: Label
var _size_scale := 1.0
var _target_scale := 1.0
var _pulse_scale := 1.0
var _pulse := 0.0
var _beat := 0.0
var _spark := 0.0
var _hit_glow := 0.0
var _miss := 0.0
var _deflating := 0.0
var _on_beat := false
var _intense := false
var _paper_col := Palette.ACCENT_CREAM
var _dancer_col := Palette.GENTLE_CHORD[3]
var _bleed_col := Palette.GENTLE_CHORD[4]
var _pop_col := Palette.GENTLE_CHORD[5]
var _spin := 0.35


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faces = HeartMesh.build_polyhedron_faces()
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	_label.add_theme_color_override("font_color", IDLE_TEXT_COLOR)
	_label.text = "Space · x1"
	add_child(_label)
	place_caption()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var rate := GROW_SMOOTH_SPEED if _target_scale > _size_scale else DEFLATE_TRACK_SPEED
	_size_scale = lerpf(_size_scale, _target_scale, 1.0 - exp(-rate * dt))
	var spin_speed := maxf(0.55, 1.15 + _hit_glow * 1.45 - _deflating * 0.35)
	_spin += dt * spin_speed
	queue_redraw()


func apply_backing_panel(panel: StyleBoxFlat) -> void:
	_label.add_theme_stylebox_override("normal", panel)
	place_caption()


func update_heart(view: Dictionary, chord: Array, intense: bool, touch_mode: bool) -> void:
	_target_scale = float(view["size_scale"])
	_pulse_scale = float(view["pulse_scale"])
	_pulse = float(view["pulse"])
	_beat = float(view["beat"])
	_spark = float(view["spark"])
	_hit_glow = float(view["hit_glow"])
	_miss = float(view.get("miss", 0.0))
	_deflating = float(view.get("deflating", 0.0))
	_on_beat = bool(view["on_beat"])
	_intense = intense

	var active := chord if chord.size() >= 6 else Palette.GENTLE_CHORD
	var base_paper: Color = active[0]
	_paper_col = Palette.ACCENT_CREAM if base_paper.get_luminance() < 0.15 else base_paper
	_dancer_col = active[3] as Color
	_bleed_col = active[4] as Color
	_pop_col = active[5] as Color

	var raw_caption := str(view["caption"])
	var caption := TouchHints.translate_hint(raw_caption) if touch_mode else raw_caption
	if _label.text != caption:
		_label.text = caption
	var text_col := IDLE_TEXT_COLOR
	if _miss > 0.25:
		text_col = MISS_TEXT_COLOR
	elif _hit_glow > 0.25 and _intense:
		text_col = _pop_col
	elif _on_beat:
		text_col = Palette.ACCENT_CREAM
	_label.add_theme_color_override("font_color", text_col)
	place_caption()
	queue_redraw()


func place_caption() -> void:
	if _label == null:
		return
	_label.reset_size()
	_label.position = Vector2(-roundf(_label.size.x * 0.5), -_label.size.y)


func _draw() -> void:
	var label_h := _label.size.y if _label != null else 24.0
	var tip_y := -label_h - TIP_GAP
	var miss_prog := 1.0 - _miss
	var miss_damped := sin(miss_prog * PI) * (1.0 - miss_prog * 0.55) if _miss > 0.001 else 0.0
	var hit_punch := 1.0 + _spark * 0.12 - miss_damped * MISS_BREATH_DIP
	var draw_scale := BASE_SCALE * _size_scale * _pulse_scale * hit_punch
	var shiver_x := sin(miss_prog * TAU * 2.5) * miss_damped * MISS_SHIVER_PX
	var center := Vector2(shiver_x, tip_y - 0.58 * draw_scale)

	if _hit_glow > 0.02:
		draw_background_beams(center, draw_scale)
	if _spark > 0.02:
		draw_poly_shards(center, draw_scale)

	var shake_wave := sin(miss_prog * TAU * 2.0) * miss_damped
	var exhale_nod := sin(clampf(_deflating * 1.4, 0.0, 1.0) * PI * 0.5) * DEFLATE_NOD_PITCH
	var basis := Basis.from_euler(Vector3(
		-0.12 - _pulse * 0.14 - _spark * 0.10 - miss_damped * MISS_NOD_PITCH - exhale_nod,
		sin(_spin) * 0.46 + shake_wave * MISS_HEAD_SHAKE,
		sin(_spin * 0.65) * 0.07 + shake_wave * 0.14
	))
	var cam := Vector3(0.0, 0.0, CAMERA_DIST)
	var glow_mix := smoothstep(0.0, 1.0, _hit_glow) * (0.94 if _intense else 0.72)

	var visible_tris: Array[Dictionary] = []
	for face: Dictionary in _faces:
		var local_a: Vector3 = face["a"]
		var local_b: Vector3 = face["b"]
		var local_c: Vector3 = face["c"]
		var ra: Vector3 = basis * local_a
		var rb: Vector3 = basis * local_b
		var rc: Vector3 = basis * local_c
		var rn: Vector3 = (basis * (face["n"] as Vector3)).normalized()
		var mid := (ra + rb + rc) / 3.0
		if rn.dot(cam - mid) <= 0.0:
			continue

		var pa := project_point(ra, center, draw_scale)
		var pb := project_point(rb, center, draw_scale)
		var pc := project_point(rc, center, draw_scale)
		if _intense and _spark > 0.38:
			var band := floorf((mid.y + 0.6) * 5.0)
			if fposmod(band + floorf(_beat * 3.0), 4.0) < 1.0:
				var tear := Vector2((1.0 if int(band) % 2 == 0 else -1.0) * _spark * 4.2, 0.0)
				pa += tear
				pb += tear
				pc += tear

		var mineral := HeartMesh.shade_facet(rn, _pulse * (1.0 - miss_damped * 0.45))
		var col := mineral
		if glow_mix > 0.005:
			var local_mid := (local_a + local_b + local_c) / 3.0
			var club_lit := HeartMesh.shade_chord_facet(local_mid, rn, _pulse, _beat, _paper_col, _dancer_col, _bleed_col, _pop_col)
			col = mineral.lerp(club_lit, glow_mix)
		if miss_damped > 0.01:
			col = col.darkened(miss_damped * 0.22)

		visible_tris.append({
			"z": mid.z,
			"pts": PackedVector2Array([pa, pb, pc]),
			"col": col,
		})

	visible_tris.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["z"]) < float(y["z"]))

	if miss_damped > 0.04 and _hit_glow <= 0.06:
		draw_miss_echo(visible_tris, miss_damped)

	# Risograph chromatic misregistration ghosts (left bleed / right pop) like strobe_pass.gdshader!
	if _hit_glow > 0.04:
		var split := (2.5 + _spark * 8.5 + _hit_glow * 3.0) * sqrt(_size_scale) * (1.0 if _intense else 0.45)
		var bleed_ghost := Color(_bleed_col, _hit_glow * (0.68 if _intense else 0.34))
		var pop_ghost := Color(_pop_col, _hit_glow * (0.62 if _intense else 0.30))
		for tri: Dictionary in visible_tris:
			var pts: PackedVector2Array = tri["pts"]
			draw_colored_polygon(shift_tri(pts, Vector2(-split, 1.2)), bleed_ghost)
			draw_colored_polygon(shift_tri(pts, Vector2(split, -1.2)), pop_ghost)

	for tri: Dictionary in visible_tris:
		var pts: PackedVector2Array = tri["pts"]
		var col: Color = tri["col"]
		draw_colored_polygon(pts, col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), col, 0.85)


static func shift_tri(pts: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	return PackedVector2Array([pts[0] + delta, pts[1] + delta, pts[2] + delta])


func draw_miss_echo(visible_tris: Array[Dictionary], miss_damped: float) -> void:
	var split := (2.5 + miss_damped * 5.5) * sqrt(_size_scale)
	var echo_col := Color(0.45, 0.49, 0.58, miss_damped * 0.25)
	for tri: Dictionary in visible_tris:
		var pts: PackedVector2Array = tri["pts"]
		draw_colored_polygon(shift_tri(pts, Vector2(-split, 0.8)), echo_col)
		draw_colored_polygon(shift_tri(pts, Vector2(split, -0.8)), echo_col)


static func project_point(v: Vector3, center: Vector2, draw_scale: float) -> Vector2:
	var persp := CAMERA_DIST / maxf(0.5, CAMERA_DIST - v.z)
	return center + Vector2(v.x, -v.y) * (draw_scale * persp)


# Sweeping spotlight cones & wall-ring wedges radiating behind the polyhedron when lit by a beat hit.
func draw_background_beams(center: Vector2, draw_scale: float) -> void:
	var alpha_base := _hit_glow * (0.42 if _intense else 0.22)
	var turn := sin(_beat * 0.8) * 0.16
	var inner_r := 0.26 * draw_scale
	var outer_r := (0.78 + _spark * 0.32) * draw_scale
	for idx in range(BEAM_ANGLES.size()):
		var ang := BEAM_ANGLES[idx] + turn * (1.0 if idx % 2 == 0 else -1.0)
		var dir := Vector2(cos(ang), sin(ang))
		var side := Vector2(-dir.y, dir.x)
		var beam_col := _bleed_col if idx % 2 == 0 else _pop_col
		var quad := PackedVector2Array([
			center + dir * inner_r - side * (0.04 * draw_scale),
			center + dir * outer_r - side * (0.16 * draw_scale),
			center + dir * outer_r + side * (0.16 * draw_scale),
			center + dir * inner_r + side * (0.04 * draw_scale),
		])
		draw_colored_polygon(quad, Color(beam_col, alpha_base))


func draw_poly_shards(center: Vector2, draw_scale: float) -> void:
	var travel := (0.66 + (1.0 - _spark) * 0.38) * draw_scale
	var length := (0.18 + _spark * 0.20) * draw_scale
	var half_w := (0.068 + _spark * 0.048) * draw_scale

	for idx in range(SHARD_DIRS.size()):
		var dir := SHARD_DIRS[idx].normalized()
		var side := Vector2(-dir.y, dir.x)
		var base := center + dir * travel
		var apex := base + dir * (length * 0.42)
		var tip := base + dir * length
		var left := apex - side * half_w
		var right := apex + side * half_w

		var accent := _pop_col if idx % 2 == 0 else _bleed_col
		var lit_col := _paper_col.lightened(0.20)
		var mid_col := accent
		var dark_col := accent.darkened(0.42)

		draw_colored_polygon(PackedVector2Array([apex, left, tip]), lit_col)
		draw_colored_polygon(PackedVector2Array([apex, tip, right]), mid_col)
		draw_colored_polygon(PackedVector2Array([apex, base, left]), mid_col)
		draw_colored_polygon(PackedVector2Array([apex, right, base]), dark_col)
