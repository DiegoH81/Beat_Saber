extends Node3D

@onready var camera_pivot: Node3D = $CameraPath/CameraFollow/CameraPivot
@onready var camera_follow: PathFollow3D = $CameraPath/CameraFollow
@onready var level_selector_pos: Marker3D = $CameraTargets/LevelSelectorPos

@onready var vivaldi_button: Area3D = $VivaldiButton
@onready var sing_sing_sing_button: Area3D = $SingSingSingButton
@onready var seven_nation_army_button: Area3D = $SevenNationArmyButton
@onready var tutorial_button: Area3D = $TutorialButton

@onready var pop_up_3d: Node3D = $PopUp3d
@onready var play_button: Area3D = $PlayButton

@export var ip: MeshInstance3D

@onready var level_buttons: Dictionary = {
	"Tutorial": $TutorialButton,
	"Vivaldi_four_seasons": $VivaldiButton,
	"Sing_Sing_Sing": $SingSingSingButton,
	"Seven_nation_army": $SevenNationArmyButton,
}

const KEY_LEVELS := {
	KEY_1: "Vivaldi_four_seasons",
	KEY_2: "Sing_Sing_Sing",
	KEY_3: "Seven_nation_army",
	KEY_4: "Tutorial",
}



func go_to_level_selector() -> void:
	var tween = create_tween().set_parallel(true)

	tween.tween_property(camera_follow,
						 "progress_ratio",
						 1.0,
						 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(camera_pivot,
						 "global_transform:basis",
						 level_selector_pos.global_transform.basis,
						 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	await tween.finished


func _refresh_level_buttons() -> void:
	for level_id in level_buttons:
		level_buttons[level_id].is_locked = not ProgressManager.is_unlocked(level_id)



func _on_play_button_pressed() -> void:
	MatchMetrics.press_play()
	go_to_level_selector()



func _on_vivaldi_button_pressed() -> void:
	SceneManager.request_level("Vivaldi_four_seasons")

func _on_sing_sing_sing_pressed() -> void:
	SceneManager.request_level("Sing_Sing_Sing")

func _on_seven_nation_army_button_pressed() -> void:
	SceneManager.request_level("Seven_nation_army")

func _on_tutorial_button_pressed() -> void:
	SceneManager.request_level("Tutorial")


func _ready() -> void:
	if not multiplayer.is_server():
		$CameraPath/CameraFollow/CameraPivot/Camera3D.current = true
		$CameraPath/CameraFollow/CameraPivot/Camera3D/WaitingPanel.show()
		for control: Node3D in [play_button, pop_up_3d, $TitleMainMenu, $TitleLevels, ip] + level_buttons.values():
			control.hide()
			control.process_mode = Node.PROCESS_MODE_DISABLED
		set_process(false)
		return

	MatchMetrics.open_host_menu()
	var notice := NetworkManager.take_notice()
	if not notice.is_empty():
		_show_host_notice.call_deferred(notice)
	var host_ip := _get_host_ip()
	var ip_text := ip.mesh as TextMesh
	ip_text.text = "Invita a tu amigo: " + host_ip if not host_ip.is_empty() else "IP no disponible"
	ip.show()

	play_button.is_enabled = false
	pop_up_3d.visible = true
	if pop_up_3d.has_signal("popup_finished"):
		pop_up_3d.popup_finished.connect(_on_popup_finished)

	ProgressManager.progress_changed.connect(_refresh_level_buttons)
	_refresh_level_buttons()


func _show_host_notice(message: String) -> void:
	# Espera a que SceneManager.to_menu() termine el fade y recoloque al jugador.
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		print("[Aviso P1] El menú se cerró antes de mostrar el aviso")
		return
	# En VR se ve por la XRCamera3D del jugador; sin VR, por la cámara actual
	# del viewport (la Camera3D del menú tiene current = true).
	var camera: Node3D = null
	if get_viewport().use_xr and is_instance_valid(SceneManager.player_vr):
		camera = SceneManager.player_vr.find_child("XRCamera3D", true, false) as Node3D
	if not camera:
		camera = get_viewport().get_camera_3d()
	print("[Aviso P1] Mostrando '%s' en %s" % [message, camera.get_path() if camera else "<sin cámara>"])
	Notice3D.display_on(camera, message, "Puede volver a unirse con tu IP", 5.0)


func _get_host_ip() -> String:
	var addresses := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address == "0.0.0.0":
			continue
		if not addresses.has(address):
			addresses.append(address)

	if addresses.size() == 1:
		return addresses[0]
	if addresses.is_empty() or not OS.has_feature("windows"):
		return ""

	var output: Array = []
	var route_command := OS.get_environment("SystemRoot").path_join("System32/route.exe")
	if OS.execute(route_command, ["print", "-4", "0.0.0.0"], output) != 0:
		return ""

	var preferred_ip := ""
	var best_metric := -1
	for line in String(output[0]).split("\n", false):
		var columns := line.replace("\t", " ").strip_edges().split(" ", false)
		if columns.size() != 5 or columns[0] != "0.0.0.0" or columns[1] != "0.0.0.0":
			continue
		if not addresses.has(columns[3]) or not columns[4].is_valid_int():
			continue
		var metric := columns[4].to_int()
		if best_metric == -1 or metric < best_metric:
			preferred_ip = columns[3]
			best_metric = metric
	return preferred_ip


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("TEMPORAL_TEST"):
		SceneManager.request_level("Tutorial")


func _on_popup_finished() -> void:
	play_button.is_enabled = true


func _on_exit_button_area_entered(_area: Area3D) -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if KEY_LEVELS.has(event.keycode):
			_request_toggle_level(KEY_LEVELS[event.keycode])


func _has_remote_peers() -> bool:
	return multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty()


func _request_toggle_level(level_id: String) -> void:
	if multiplayer.is_server():
		_apply_toggle_level(level_id)
		if _has_remote_peers():
			_toggle_level_on_clients.rpc(level_id)
	else:
		_toggle_level_on_server.rpc_id(1, level_id)


@rpc("any_peer", "call_remote", "reliable")
func _toggle_level_on_server(level_id: String) -> void:
	if not multiplayer.is_server():
		return
	_apply_toggle_level(level_id)
	_toggle_level_on_clients.rpc(level_id)


@rpc("authority", "call_remote", "reliable")
func _toggle_level_on_clients(level_id: String) -> void:
	_apply_toggle_level(level_id)


func _apply_toggle_level(level_id: String) -> void:
	ProgressManager.debug_toggle_level(level_id)
