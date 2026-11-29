extends Node3D
class_name AmmoHologram

const COLOR_OK := Color(0.30, 0.92, 1.0)
const COLOR_LOW := Color(1.0, 0.72, 0.16)
const COLOR_EMPTY := Color(1.0, 0.18, 0.24)
const MAX_COLOR := Color(0.60, 0.74, 0.78)
const SEGMENTS := 12
const LOW_RATIO := 0.25
const PANEL_SIZE := Vector2(0.46, 0.243)
const SEGMENT_GAP := 0.007
const SEGMENT_HEIGHT := 0.021
const BAR_WIDTH := 0.368
const BAR_Y := -0.070
const HOLOGRAM_SCALE := 1.3
## Esquinas: chaflán, largo de cada brazo y grosor de la línea.
const CHAMFER := 0.040
const BRACKET_ARM_X := 0.064
const BRACKET_ARM_Y := 0.026
const BRACKET_WIDTH := 0.0046
const CAPTION_Y := 0.080
## El número termina en COUNT_X y el máximo empieza en MAX_X, con la misma línea base.
const COUNT_X := -0.016
const MAX_X := 0.006
const BASELINE_Y := -0.030
const MESSAGE_Y := 0.005
const COUNT_SIZE := 100
const MAX_SIZE := 56
const MESSAGE_SIZE := 52

var _root: Node3D

var _panel: MeshInstance3D
var _brackets: MeshInstance3D
var _halo: MeshInstance3D
var _count: Label3D
var _max_label: Label3D
var _caption: Label3D
var _segments: Array[MeshInstance3D] = []
var _blink: Tween
var _reload_tween: Tween
var _pulse_tween: Tween
var _reloading := false
var _ammo := 0
var _max_ammo := 1


func _ready() -> void:
	_build()


func set_ammo(current: int, max_ammo: int) -> void:
	_ammo = current
	_max_ammo = maxi(max_ammo, 1)
	if _reloading:
		_end_reload()
	_refresh()
	if current > 0:
		_pulse()


func start_reload(duration: float) -> void:
	_reloading = true
	_stop_blink()
	_set_color(COLOR_OK)
	_show_message("RECARGANDO")
	_caption.text = "MUNICIÓN"
	if _reload_tween:
		_reload_tween.kill()
	_reload_tween = create_tween()
	_reload_tween.tween_method(_fill_segments, 0.0, 1.0, maxf(duration, 0.05))
	_start_blink(0.35, 0.55)


func _end_reload() -> void:
	_reloading = false
	if _reload_tween:
		_reload_tween.kill()


func _refresh() -> void:
	var ratio := float(_ammo) / float(_max_ammo)
	_fill_segments(ratio)
	_stop_blink()
	if _ammo <= 0:
		_set_color(COLOR_EMPTY)
		_show_message("RECARGA [R]")
		_caption.text = "SIN MUNICIÓN"
		_start_blink(0.22, 0.25)
		return

	_set_color(COLOR_LOW if ratio <= LOW_RATIO else COLOR_OK)
	_show_count()
	_caption.text = "MUNICIÓN"


func _show_count() -> void:
	_count.text = str(_ammo)
	_count.font_size = COUNT_SIZE
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.position = Vector3(COUNT_X, _y_for_baseline(_count, BASELINE_Y), 0.002)
	_max_label.text = "/%d" % _max_ammo
	_max_label.visible = true
	_halo.position = Vector3(COUNT_X - 0.055, MESSAGE_Y, 0.001)


func _show_message(text: String) -> void:
	_count.text = text
	_count.font_size = MESSAGE_SIZE
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.position = Vector3(0, MESSAGE_Y, 0.002)
	_max_label.visible = false
	_halo.position = Vector3(0, MESSAGE_Y, 0.001)


## Altura a la que va un Label3D centrado para que su línea base quede en baseline.
func _y_for_baseline(label: Label3D, baseline: float) -> float:
	var ascent := label.font.get_ascent(label.font_size)
	var descent := label.font.get_descent(label.font_size)
	return baseline + (ascent - descent) * 0.5 * label.pixel_size


func _fill_segments(ratio: float) -> void:
	var lit := ceili(clampf(ratio, 0.0, 1.0) * SEGMENTS)
	for i in _segments.size():
		var material := _segments[i].material_override as StandardMaterial3D
		material.albedo_color.a = 0.95 if i < lit else 0.12


func _set_color(color: Color) -> void:
	_count.modulate = color
	_caption.modulate = Color(color.lerp(MAX_COLOR, 0.35), 0.95)
	(_brackets.material_override as StandardMaterial3D).albedo_color = Color(color, 0.95)
	(_halo.material_override as StandardMaterial3D).albedo_color = Color(color, 0.16)
	var panel_material := _panel.material_override as StandardMaterial3D
	panel_material.albedo_color = Color(color.darkened(0.80), 0.45)
	for segment in _segments:
		var material := segment.material_override as StandardMaterial3D
		material.albedo_color = Color(color, material.albedo_color.a)


func _start_blink(period: float, low_alpha: float) -> void:
	_blink = create_tween().set_loops()
	_blink.tween_property(_count, "transparency", 1.0 - low_alpha, period)
	_blink.tween_property(_count, "transparency", 0.0, period)


func _stop_blink() -> void:
	if _blink:
		_blink.kill()
	_count.transparency = 0.0


func _pulse() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	_count.scale = Vector3.ONE * 1.08
	_pulse_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(_count, "scale", Vector3.ONE, 0.08)


# Construcción ---------------------------------------------------------------

func _build() -> void:
	_root = Node3D.new()
	_root.scale = Vector3.ONE * HOLOGRAM_SCALE
	add_child(_root)
	_panel = _mesh(_panel_mesh(), Vector3.ZERO, -1)
	var glass := _panel.material_override as StandardMaterial3D
	glass.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_brackets = _mesh(_bracket_mesh(), Vector3(0, 0, 0.002), 1)

	_halo = _quad(Vector2(0.26, 0.17), Vector3.ZERO, 0)
	(_halo.material_override as StandardMaterial3D).albedo_texture = _halo_texture()

	_caption = _label(32, Vector3(0, CAPTION_Y, 0.002), _font(0.0, 13))
	_count = _label(COUNT_SIZE, Vector3.ZERO, _font(0.9, 2))
	_max_label = _label(MAX_SIZE, Vector3.ZERO, _font(0.0, 0))
	_max_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_max_label.modulate = MAX_COLOR
	_max_label.position = Vector3(MAX_X, _y_for_baseline(_max_label, BASELINE_Y), 0.002)

	var segment_width := (BAR_WIDTH - SEGMENT_GAP * (SEGMENTS - 1)) / SEGMENTS
	var start_x := -BAR_WIDTH * 0.5 + segment_width * 0.5
	for i in SEGMENTS:
		var x := start_x + i * (segment_width + SEGMENT_GAP)
		_segments.append(_quad(Vector2(segment_width, SEGMENT_HEIGHT), Vector3(x, BAR_Y, 0.002), 1))
	_refresh()


## Fondo rectangular con las cuatro esquinas cortadas.
func _panel_mesh() -> ArrayMesh:
	var half := PANEL_SIZE * 0.5
	var points := PackedVector2Array([
		Vector2(-half.x + CHAMFER, half.y), Vector2(half.x - CHAMFER, half.y),
		Vector2(half.x, half.y - CHAMFER), Vector2(half.x, -half.y + CHAMFER),
		Vector2(half.x - CHAMFER, -half.y), Vector2(-half.x + CHAMFER, -half.y),
		Vector2(-half.x, -half.y + CHAMFER), Vector2(-half.x, half.y - CHAMFER),
	])
	var vertices := PackedVector3Array()
	for i in Geometry2D.triangulate_polygon(points):
		vertices.append(Vector3(points[i].x, points[i].y, 0.0))
	return _triangles(vertices)


## Las cuatro esquinas brillantes, dibujadas a partir de la superior derecha.
func _bracket_mesh() -> ArrayMesh:
	var half := PANEL_SIZE * 0.5
	var miter := BRACKET_WIDTH * 0.414
	var outer := PackedVector2Array([
		Vector2(half.x, half.y - CHAMFER - BRACKET_ARM_Y), Vector2(half.x, half.y - CHAMFER),
		Vector2(half.x - CHAMFER, half.y), Vector2(half.x - CHAMFER - BRACKET_ARM_X, half.y),
	])
	var inner := PackedVector2Array([
		Vector2(half.x - BRACKET_WIDTH, outer[0].y),
		Vector2(half.x - BRACKET_WIDTH, half.y - CHAMFER - miter),
		Vector2(half.x - CHAMFER - miter, half.y - BRACKET_WIDTH),
		Vector2(outer[3].x, half.y - BRACKET_WIDTH),
	])
	var vertices := PackedVector3Array()
	for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		for i in outer.size() - 1:
			for point in [outer[i], outer[i + 1], inner[i + 1], outer[i], inner[i + 1], inner[i]]:
				vertices.append(Vector3(point.x * corner.x, point.y * corner.y, 0.0))
	return _triangles(vertices)


func _triangles(vertices: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Degradado circular para el resplandor detrás del número.
func _halo_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _font(embolden: float, spacing: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = embolden
	font.spacing_glyph = spacing
	return font


func _quad(size: Vector2, pos: Vector3, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	return _mesh(quad, pos, priority)


func _mesh(shape: Mesh, pos: Vector3, priority: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.no_depth_test = true
	material.disable_fog = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = priority
	material.albedo_color = Color(COLOR_OK, 0.9)
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = pos
	_root.add_child(mesh)
	return mesh


func _label(size: int, pos: Vector3, font: Font) -> Label3D:
	var label := Label3D.new()
	label.font = font
	label.font_size = size
	label.pixel_size = 0.0009
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.no_depth_test = true
	label.fixed_size = false
	label.render_priority = 2
	label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = pos
	_root.add_child(label)
	return label
