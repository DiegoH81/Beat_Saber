class_name Notice2D
extends CanvasLayer

## Aviso en pantalla (2D) que sobrevive a cambios de escena. Se usa en P2.

const NODE_NAME := "Notice2D"
const FADE_TIME := 0.3

var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _tween: Tween


static var _instance: Notice2D


static func display(tree: SceneTree, title: String, subtitle := "", duration := 0.0) -> void:
	if not is_instance_valid(_instance):
		_instance = Notice2D.new()
		_instance.name = NODE_NAME
		tree.root.add_child.call_deferred(_instance)
	_instance.show_message(title, subtitle, duration)


static func dismiss(_tree: SceneTree) -> void:
	if is_instance_valid(_instance):
		_instance.hide_message()


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	var band := CenterContainer.new()
	band.set_anchors_preset(Control.PRESET_TOP_WIDE)
	band.offset_top = 24
	band.offset_bottom = 180
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.03, 0.12, 0.88)
	style.border_color = Color(0.92, 0.17, 0.92)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 16
	style.content_margin_bottom = 16

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_panel.visible = false
	band.add_child(_panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)

	_title = _make_label(34, Color.WHITE)
	_subtitle = _make_label(22, Color(0.85, 0.8, 0.95))
	box.add_child(_title)
	box.add_child(_subtitle)


func _make_label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## duration <= 0 deja el aviso visible hasta llamar a hide_message().
func show_message(title: String, subtitle := "", duration := 0.0) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_subtitle.visible = not subtitle.is_empty()
	if not is_inside_tree():
		await ready
	_panel.visible = true
	_restart_tween()
	_tween.tween_property(_panel, "modulate:a", 1.0, FADE_TIME)
	if duration > 0.0:
		_tween.tween_interval(duration)
		_tween.tween_property(_panel, "modulate:a", 0.0, FADE_TIME)
		_tween.tween_callback(_panel.hide)


func hide_message() -> void:
	if not is_inside_tree() or not _panel.visible:
		return
	_restart_tween()
	_tween.tween_property(_panel, "modulate:a", 0.0, FADE_TIME)
	_tween.tween_callback(_panel.hide)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
