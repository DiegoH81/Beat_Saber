extends XROrigin3D

signal pause

@export_category("Dependencies")
@export var camera: XRCamera3D
@export var head: Node3D
@export var left_sword: Node3D
@export var right_sword: Node3D
@export var left_hand: Node3D
@export var right_hand: Node3D
@export var ring: MeshInstance3D
@export var fade: MeshInstance3D

@export_category("Attributes")
@export var mouse_sensitivity: float = 0.003
@export var move_speed: float = 3.0

var xr_interface: OpenXRInterface
var is_vr_active: bool = false
var rotation_target: Vector3 = Vector3.ZERO

const SWORD_SCENE: PackedScene = preload("res://levels_data/data/Tutorial/models/sword.glb")
const HOLD_TIME: float = 1.5
const HEAD_TRACKING_TIMEOUT: float = 3.0
var timer = HOLD_TIME
var is_paused: bool = false
var _fade_alpha: float = 0.0
var _had_head_tracking := false
var _head_tracking_lost_for := 0.0

func _ready() -> void:
	ring.visible = false
	
	right_sword.add_child(SWORD_SCENE.instantiate())
	left_sword.add_child(SWORD_SCENE.instantiate())

	if not multiplayer.is_server():
		set_body_visible(false)
		set_process(false)
		set_process_unhandled_input(false)
		return

	xr_interface = XRServer.find_interface("OpenXR") as OpenXRInterface
	if xr_interface:
		xr_interface.session_stopping.connect(_on_xr_session_lost)
		xr_interface.session_loss_pending.connect(_on_xr_session_lost)
		xr_interface.instance_exiting.connect(_on_xr_session_lost)
	
	if xr_interface and xr_interface.is_initialized():
		enable_vr_mode()
	else:
		enable_keyboard_mode()

func set_body_visible(value: bool) -> void:
	$Body.visible = value

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Toggle VR"):
		if is_vr_active:
			enable_keyboard_mode()
		else:
			enable_vr_mode()
		return

	if not is_vr_active and event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotation_target.y -= event.relative.x * mouse_sensitivity
		rotation_target.x -= event.relative.y * mouse_sensitivity
		rotation_target.x = clamp(rotation_target.x, deg_to_rad(-89), deg_to_rad(89))
		
		camera.rotation.x = rotation_target.x
		rotation.y = rotation_target.y

func enable_vr_mode() -> void:
	if SceneManager.vr_failure_active or not xr_interface or not xr_interface.is_initialized():
		return
	if xr_interface.get_session_state() >= OpenXRInterface.SESSION_STATE_STOPPING:
		return
	_had_head_tracking = false
	_head_tracking_lost_for = 0.0
	is_vr_active = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().use_xr = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	print("VR enabled (Server)")

func enable_keyboard_mode() -> void:
	is_vr_active = false
	get_viewport().use_xr = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) 
	rotation_target = Vector3.ZERO
	rotation = Vector3.ZERO
	print("WIMP on (Server)")

func _process(delta: float) -> void:
	if SceneManager.vr_failure_active:
		ring.hide()
		return
	if is_vr_active:
		_check_head_tracking(delta)
		if not is_vr_active:
			return

	if not is_paused and right_hand.global_position.distance_to(left_hand.global_position) < 0.15:
		ring.visible = true
		timer -= delta
		var mat: ShaderMaterial = ring.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("progress", 1.0 - timer / HOLD_TIME)
		if timer <= 0:
			pause.emit()
			timer = HOLD_TIME
			is_paused = true
	else:
		timer = HOLD_TIME
		ring.visible = false

	if is_vr_active:
		camera.global_transform = Transform3D(camera.global_transform.basis, head.global_position)
		return

	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1
	
	input_dir = input_dir.normalized()

	var forward := camera.global_transform.basis.z
	var right := camera.global_transform.basis.x
	
	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()

	var move_direction := (forward * input_dir.y + right * input_dir.x)
	global_position += move_direction * move_speed * delta
	
	if Input.is_key_pressed(KEY_SPACE):
		global_position.y += move_speed * delta
	if Input.is_key_pressed(KEY_SHIFT):
		global_position.y -= move_speed * delta

func _check_head_tracking(delta: float) -> void:
	if not xr_interface.is_initialized():
		_on_xr_session_lost()
		return

	var tracker := XRServer.get_tracker(&"head") as XRPositionalTracker
	var pose := tracker.get_pose(&"default") if tracker else null
	if pose and pose.has_tracking_data and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE:
		_had_head_tracking = true
		_head_tracking_lost_for = 0.0
	elif _had_head_tracking:
		_head_tracking_lost_for += delta
		if _head_tracking_lost_for >= HEAD_TRACKING_TIMEOUT:
			_on_xr_session_lost()

func _on_xr_session_lost() -> void:
	if is_vr_active:
		enable_keyboard_mode()
		SceneManager.show_vr_failure.call_deferred()

func fade_to(target: float, duration: float = 0.5) -> void:
	var mat := fade.material_override as ShaderMaterial
	if mat == null:
		return

	var target_alpha := 1.0 - target
	fade.visible = true

	if duration > 0.0:
		var tw := create_tween()
		tw.tween_method(
			func(v: float) -> void:
				_fade_alpha = v
				mat.set_shader_parameter("alpha", v),
			_fade_alpha, target_alpha, duration)
		await tw.finished
	else:
		_fade_alpha = target_alpha
		mat.set_shader_parameter("alpha", target_alpha)

	if target_alpha <= 0.0:
		fade.visible = false
