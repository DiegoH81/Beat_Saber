extends Control

const RED := Color(1.0, 0.10, 0.16)
const AMBER := Color(1.0, 0.76, 0.12)
const DARK := Color(0.09, 0.0, 0.02)
const EDGE_DEPTH := 170.0
const STRIPE_HEIGHT := 22.0
const STRIPE_WIDTH := 30.0
const STRIPE_SPEED := 110.0
const PANEL_SIZE := Vector2(660.0, 178.0)
const PANEL_TOP := 76.0
const CHAMFER := 28.0
const INTRO_TIME := 0.22
const PULSE_SLOW := 1.8
const PULSE_FAST := 3.0

var _duration := 1.0
var _elapsed := 0.0
var _phase := 0.0
var _font: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.0
	_font.spacing_glyph = 3
	hide()
	set_process(false)


func start(duration: float) -> void:
	_duration = maxf(duration, 0.05)
	_elapsed = 0.0
	_phase = 0.0
	set_process(true)
	queue_redraw()


func stop() -> void:
	set_process(false)
	hide()


func _process(delta: float) -> void:
	_elapsed += delta
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	_phase += delta * lerpf(PULSE_SLOW, PULSE_FAST, progress)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * cos(_phase * TAU)
	var intro := clampf(_elapsed / INTRO_TIME, 0.0, 1.0)

	draw_rect(Rect2(Vector2.ZERO, size), Color(RED, 0.28 * (1.0 - intro)))
	_draw_edges(lerpf(0.30, 0.68, pulse))
	_draw_stripes(0.0, 1.0)
	_draw_stripes(size.y - STRIPE_HEIGHT, -1.0)

	var zoom := 1.0 + 0.45 * pow(1.0 - intro, 3.0)
	var shake := sin(_elapsed * 95.0) * 9.0 * maxf(0.0, 1.0 - _elapsed / (INTRO_TIME * 2.0))
	var center := Vector2(size.x * 0.5 + shake, PANEL_TOP + PANEL_SIZE.y * 0.5)
	draw_set_transform(center, 0.0, Vector2.ONE * zoom)
	_draw_panel(pulse)
	draw_set_transform(Vector2.ZERO)


func _draw_edges(alpha: float) -> void:
	var outer := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var d := EDGE_DEPTH
	var inner := [Vector2(d, d), Vector2(size.x - d, d), size - Vector2(d, d), Vector2(d, size.y - d)]
	var solid := Color(RED, alpha)
	var clear := Color(RED, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		draw_polygon(
			PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]),
			PackedColorArray([solid, solid, clear, clear]))


func _draw_stripes(y: float, direction: float) -> void:
	var band := Rect2(0.0, y, size.x, STRIPE_HEIGHT)
	draw_rect(band, Color(DARK, 0.9))
	var area := PackedVector2Array([
		band.position, Vector2(band.end.x, band.position.y),
		band.end, Vector2(band.position.x, band.end.y)])
	var step := STRIPE_WIDTH * 2.0
	var x := fposmod(_elapsed * STRIPE_SPEED * direction, step) - step
	while x < size.x + STRIPE_HEIGHT:
		var stripe := PackedVector2Array([
			Vector2(x, band.end.y), Vector2(x + STRIPE_HEIGHT, y),
			Vector2(x + STRIPE_HEIGHT + STRIPE_WIDTH, y), Vector2(x + STRIPE_WIDTH, band.end.y)])
		for piece in Geometry2D.intersect_polygons(stripe, area):
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, AMBER)
		x += step


func _draw_panel(pulse: float) -> void:
	var half := PANEL_SIZE * 0.5
	var outline := PackedVector2Array([
		Vector2(-half.x + CHAMFER, -half.y), Vector2(half.x - CHAMFER, -half.y),
		Vector2(half.x, -half.y + CHAMFER), Vector2(half.x, half.y - CHAMFER),
		Vector2(half.x - CHAMFER, half.y), Vector2(-half.x + CHAMFER, half.y),
		Vector2(-half.x, half.y - CHAMFER), Vector2(-half.x, -half.y + CHAMFER)])
	draw_colored_polygon(outline, Color(DARK.lerp(RED, pulse * 0.30), 0.86))
	outline.append(outline[0])
	draw_polyline(outline, Color(RED, 0.22 + 0.25 * pulse), 14.0, true)
	draw_polyline(outline, RED.lerp(Color.WHITE, pulse * 0.45), 3.0, true)

	var split := 2.0 + 5.0 * pulse
	_draw_text("PELIGRO", -split, -5.0, 82, Color(0.1, 0.9, 1.0, 0.55))
	_draw_text("PELIGRO", split, -5.0, 82, Color(RED, 0.85))
	_draw_text("PELIGRO", 0.0, -5.0, 82, Color.WHITE.lerp(AMBER, 1.0 - pulse), 8)
	for side in [-1.0, 1.0]:
		_draw_alert_icon(Vector2(side * 253.0, -36.0), 1.0 + 0.10 * pulse)

	_draw_text("CAMBIA DE TORRETA", 0.0, 37.0, 30, Color.WHITE, 6)
	_draw_countdown(Rect2(-half.x + 40.0, half.y - 34.0, PANEL_SIZE.x - 150.0, 12.0))


func _draw_alert_icon(center: Vector2, zoom: float) -> void:
	var triangle := PackedVector2Array([
		center + Vector2(0, -34) * zoom,
		center + Vector2(37, 30) * zoom,
		center + Vector2(-37, 30) * zoom])
	draw_colored_polygon(triangle, AMBER)
	draw_rect(Rect2(center + Vector2(-4.5, -12) * zoom, Vector2(9, 23) * zoom), DARK)
	draw_rect(Rect2(center + Vector2(-4.5, 16) * zoom, Vector2(9, 9) * zoom), DARK)


func _draw_countdown(bar: Rect2) -> void:
	var left := maxf(_duration - _elapsed, 0.0)
	var ratio := left / _duration
	draw_rect(bar, Color(1, 1, 1, 0.14))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), RED.lerp(AMBER, ratio))
	draw_string(_font, Vector2(bar.end.x + 16.0, bar.end.y + 4.0), "%.1f s" % left,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)


func _draw_text(text: String, x: float, baseline: float, font_size: int, color: Color, outline := 0) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := Vector2(x - width * 0.5, baseline)
	if outline > 0:
		draw_string_outline(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(DARK, 0.95))
	draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
