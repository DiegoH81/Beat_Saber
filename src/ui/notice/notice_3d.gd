class_name Notice3D
extends Node3D

## Aviso flotante pegado a la cámara (sirve en VR). Se usa en P1.

const NODE_NAME := "Notice3D"
const FADE_TIME := 0.4
const OFFSET := Vector3(0.0, -0.12, -1.2)

var _material: StandardMaterial3D
var _title: Label3D
var _subtitle: Label3D
var _bg_alpha := 0.88
var _tween: Tween


static func display_on(camera: Node3D, title: String, subtitle := "", duration := 5.0) -> void:
	if not is_instance_valid(camera):
		return
	var notice := camera.get_node_or_null(NODE_NAME) as Notice3D
	if not notice:
		notice = Notice3D.new()
		notice.name = NODE_NAME
		camera.add_child(notice)
	notice.show_message(title, subtitle, duration)


func _init() -> void:
	position = OFFSET

	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true
	_material.disable_fog = true
	_material.render_priority = 10
	_material.albedo_color = Color(0.06, 0.03, 0.12, _bg_alpha)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.26)
	var bg := MeshInstance3D.new()
	bg.mesh = quad
	bg.material_override = _material
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bg)

	_title = _make_label(64, Color.WHITE, Vector3(0, 0.04, 0.005))
	_subtitle = _make_label(40, Color(0.92, 0.6, 0.95), Vector3(0, -0.06, 0.005))
	add_child(_title)
	add_child(_subtitle)
	_set_alpha(0.0)


func _make_label(size: int, color: Color, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.font_size = size
	label.pixel_size = 0.001
	label.modulate = color
	label.outline_size = 8
	label.no_depth_test = true
	label.render_priority = 11
	label.outline_render_priority = 10
	label.shaded = false
	label.double_sided = false
	label.position = pos
	return label


func show_message(title: String, subtitle := "", duration := 5.0) -> void:
	_title.text = title
	_subtitle.text = subtitle
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_alpha, 0.0, 1.0, FADE_TIME)
	if duration > 0.0:
		_tween.tween_interval(duration)
		_tween.tween_method(_set_alpha, 1.0, 0.0, FADE_TIME)
		_tween.tween_callback(queue_free)


func _set_alpha(alpha: float) -> void:
	_material.albedo_color.a = _bg_alpha * alpha
	_title.modulate.a = alpha
	_title.outline_modulate.a = alpha
	_subtitle.modulate.a = alpha
	_subtitle.outline_modulate.a = alpha
