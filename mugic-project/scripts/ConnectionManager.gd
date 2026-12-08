extends Node

@onready var connection_ui = $ControllerConnectionUI
@onready var device_name_entry = $ControllerConnectionUI/DeviceNameEntry
@onready var found_devices_text_list = $ControllerConnectionUI/FoundDevicesList
@onready var disconnect_button = $ControllerConnectionUI/DisconnectButton
@onready var play_button = $ControllerConnectionUI/PlayButton
@onready var mugic: MugicParser = $MugicParser
@onready var preview_ui = $PreviewUI

@onready var multiplayer_menu = $CanvasLayer/MultiplayerMenu
@onready var room_entry = $CanvasLayer/MultiplayerMenu/MarginContainer/VBoxContainer/RoomEntry

var bluetooth_manager: BluetoothManager
var target_device_name = "muba4fb6" # this is Tracy's mugic as default
var found_devices = [] # ble keeps track of discovered devices too but not sure where
var target_device_info = {}
var target_device : BleDevice
const MUGIC_SERVICE = "00005501-0000-1000-8000-00805f9b34fb"
const DATA_CHARACTERISTIC = "0000113b-0000-1000-8000-00805f9b34fb"

const Player = preload("res://scenes/test-player.tscn")
const PORT = 6767 # gotta make sure whatever port we use is free
var enet_peer = ENetMultiplayerPeer.new()

# Added a motion signal for data transmission across scenes
signal motion_updated(data: Dictionary)

func _ready():
	# debug only section
	play_button.disabled = false
	
	bluetooth_manager = BluetoothManager.new()
	add_child(bluetooth_manager)

	# Connect bluetooth manager signals to handlers
	bluetooth_manager.adapter_initialized.connect(_on_initialized)
	bluetooth_manager.device_discovered.connect(_on_device_found)
	bluetooth_manager.scan_stopped.connect(_on_scan_done)
	bluetooth_manager.ble_event.connect(_on_ble_event)

	bluetooth_manager.initialize()
	
	# Connect MugicParser signal to handler
	mugic.flick_direction.connect(func(d): print("flick dir: ", d))

func _on_initialized(success: bool, error: String):
	print("Bluetooth initialized: ", success, " | Error: ", error)
	if success:
		bluetooth_manager.start_scan(10.0)

func _on_device_found(info: Dictionary):
	var name: String = info.get("name") if info.get("name") != null else ""
	print("Found device: " + name + ", at address " + info.get("address"))
	found_devices.append(info)
	found_devices_text_list.text += "\n" + name;
	if name == target_device_name:
		print("Target device found!")
		bluetooth_manager.stop_scan()
		target_device = bluetooth_manager.get_or_create_device(info.get("address"))
		target_device_info = info
		connect_to_target(info.get("address"))

func _on_scan_done():
	print("Scan complete")

func connect_to_target(address: String):
	var device = bluetooth_manager.connect_device(address)
	if device:
		device.connected.connect(_on_connected)
		device.disconnected.connect(_on_disconnected)
		device.connect_async()

func _on_services_found(services: Array):
	print("Services Found. Subscribing now.")
	target_device.subscribe_characteristic(MUGIC_SERVICE, DATA_CHARACTERISTIC)
	

func _on_ble_event(event: Dictionary) -> void:
	# React to getting data
	if (event.operation == "notification" and event.phase == "received"):
		# Parse the received raw data with parse_osc, then pass into MugicParser to get translation
		var motion_data = mugic.process_packet(parse_osc(event.data))
		
		# Sending motion data to mini game scene
		if not motion_data.is_empty():
			motion_updated.emit(motion_data)

func _on_connected():
	if (target_device):
		print("Device connected!")
		disconnect_button.disabled = false
		# Connect to relevant methods
		target_device.services_discovered.connect(_on_services_found)
		# target_device.connected.connect(_on_sensor_connected)
		# target_device.characteristic_notified.connect(_on_something_update)
		# Discover services
		target_device.discover_services()
		play_button.disabled = false
		# Setup can wait for the first notification; connection alone is not calibration.
		if connection_ui.visible:
			open_calibration_tutorial()

func _on_disconnected():
	# what to do when a device disconnects
	#print("Disconnected from device" + target_device_info["name"])
	disconnect_button.disabled = true
	target_device_info = {}
	target_device = null
	if is_instance_valid(kitchen_test):
		kitchen_test.clear_motion()
	if is_instance_valid(calibration_tutorial):
		calibration_tutorial.clear_motion()

# claude functions for parsing OSC
func read_str(buf: PackedByteArray, off: int) -> Array:
	var end := off
	while end < buf.size() and buf[end] != 0:
		end += 1
	var s := buf.slice(off, end).get_string_from_ascii()
	return [s, (end + 4) & ~3]   # skip the null and pad to a 4-byte boundary

func parse_osc(buf: PackedByteArray) -> PackedFloat32Array:
	var floats := PackedFloat32Array()
	var r := read_str(buf, 0)         # address (unused)
	r = read_str(buf, r[1])           # type tags, e.g. ",ffffff..."
	var tags: String = r[0]
	var off: int = r[1]
	var sp := StreamPeerBuffer.new()
	sp.big_endian = true              # OSC floats are big-endian
	sp.data_array = buf
	for i in range(1, tags.length()): # skip the leading ","
		if off + 4 > buf.size():
			break
		if tags[i] == "f":
			sp.seek(off)
			floats.append(sp.get_float())
		off += 4
	return floats

# When "SCAN" button is pressed, restarts scan
# Note: scan doesn't re-trigger
# "device found" if already found from before
func _on_enter_device_name() -> void:
	print("Button pressed, looking for target")
	target_device_name = device_name_entry.text
	for device in found_devices:
		if (device.get("name") == target_device_name):
			bluetooth_manager.stop_scan()
			target_device = bluetooth_manager.get_or_create_device(device.get("address"))
			connect_to_target(device.get("address"))
			target_device_info = device
			print(device)
			return
	bluetooth_manager.start_scan(10.0)

# when disconnect button is pressed
func disconnect_controller():
	target_device.disconnect()

func _on_play_button_pressed() -> void:
	connection_ui.hide()
	multiplayer_menu.show()

func _on_flick(d: Dictionary):
	print("flicked dir: ", d)

func _on_host_button_pressed() -> void:
	multiplayer_menu.hide()
	preview_ui.show()
	enet_peer.create_server(PORT)
	multiplayer.multiplayer_peer = enet_peer
	
	# Once a peer connects, spawn them in
	multiplayer.peer_connected.connect(add_player)
	
	# Spawn in the current player
	add_player(multiplayer.get_unique_id())

func _on_join_button_pressed() -> void:
	# Do not add player from here; players will spawn into client's side from MultiplayerSpawner
	multiplayer_menu.hide()
	preview_ui.show()
	enet_peer.create_client("localhost", PORT)
	multiplayer.multiplayer_peer = enet_peer

func add_player(peer_id):
	var player = Player.instantiate()
	player.name = str(peer_id)
	preview_ui.add_child(player)


# Link to Movement Test Scene
const MOVEMENT_TEST = preload("res://scenes/Joy's Testing.tscn")
const KITCHEN_TEST = preload("res://scenes/kitchen/Kitchen.tscn")
const STATION_TEST = preload("res://scenes/kitchen/KitchenStationTest.tscn")
const CALIBRATION_TUTORIAL = preload("res://scenes/CalibrationTutorial.tscn")

var movement_test: Node3D
var kitchen_test: Node3D
var calibration_tutorial: Control


func open_calibration_tutorial() -> void:
	if is_instance_valid(calibration_tutorial) or is_instance_valid(kitchen_test) or is_instance_valid(movement_test):
		return
	calibration_tutorial = CALIBRATION_TUTORIAL.instantiate()
	calibration_tutorial.parser_resets_reference = true
	calibration_tutorial.calibration_requested.connect(mugic.calibrate)
	calibration_tutorial.completed.connect(_finish_calibration_tutorial, CONNECT_DEFERRED)
	calibration_tutorial.back_requested.connect(_close_calibration_tutorial, CONNECT_DEFERRED)
	# A Control directly under this Node2D has no parent layout rectangle.
	# CanvasLayer anchors the tutorial to the viewport and keeps it above the world.
	$CanvasLayer.add_child(calibration_tutorial)
	motion_updated.connect(Callable(calibration_tutorial, "apply_motion"))
	connection_ui.hide()
	multiplayer_menu.hide()
	preview_ui.hide()


func _close_calibration_tutorial() -> void:
	if not is_instance_valid(calibration_tutorial):
		return
	motion_updated.disconnect(Callable(calibration_tutorial, "apply_motion"))
	calibration_tutorial.get_parent().remove_child(calibration_tutorial)
	calibration_tutorial.queue_free()
	calibration_tutorial = null
	connection_ui.show()


func _finish_calibration_tutorial(profile: Dictionary) -> void:
	if not is_instance_valid(calibration_tutorial):
		return
	# A disconnect can arrive before this deferred handoff is processed.
	if profile.get("calibrated", false) and not calibration_tutorial.calibrated:
		return
	_close_calibration_tutorial()
	_open_kitchen(profile)


func _on_movement_test_scene_pressed() -> void:
	# Prevent opening multiple copies.
	if is_instance_valid(movement_test) or is_instance_valid(kitchen_test) or is_instance_valid(calibration_tutorial):
		return

	# Hold the device in its neutral pose before pressing.
	# Calibration requires a valid packet to have arrived.
	mugic.calibrate()

	movement_test = MOVEMENT_TEST.instantiate()
	add_child(movement_test)

	motion_updated.connect(
		Callable(movement_test, "apply_motion")
	)

	connection_ui.hide()
	multiplayer_menu.hide()
	preview_ui.hide()


func _on_kitchen_test_pressed() -> void:
	if is_instance_valid(kitchen_test) or is_instance_valid(movement_test) or is_instance_valid(calibration_tutorial):
		return
	mugic.calibrate()
	_open_kitchen()


func _on_station_test_pressed() -> void:
	if is_instance_valid(kitchen_test) or is_instance_valid(movement_test) or is_instance_valid(calibration_tutorial):
		return
	mugic.calibrate()
	kitchen_test = STATION_TEST.instantiate()
	_show_kitchen_test()


func _open_kitchen(profile: Dictionary = {}) -> void:
	kitchen_test = KITCHEN_TEST.instantiate()
	if not profile.is_empty():
		kitchen_test.keyboard_only = profile.get("keyboard_mode", false)
		if profile.get("calibrated", false):
			kitchen_test.get_node("KitchenPlayer/MugicInput").use_calibration_profile(profile)
		else:
			kitchen_test.get_node("KitchenPlayer/MugicInput").auto_recalibration_seconds = 0.0
	_show_kitchen_test()


func _show_kitchen_test() -> void:
	kitchen_test.back_requested.connect(_close_kitchen_test, CONNECT_DEFERRED)
	add_child(kitchen_test)
	motion_updated.connect(Callable(kitchen_test, "apply_motion"))
	connection_ui.hide()
	multiplayer_menu.hide()
	preview_ui.hide()


func _close_kitchen_test() -> void:
	if not is_instance_valid(kitchen_test):
		return
	motion_updated.disconnect(Callable(kitchen_test, "apply_motion"))
	kitchen_test.clear_motion()
	remove_child(kitchen_test)
	kitchen_test.queue_free()
	kitchen_test = null
	connection_ui.show()


func _on_area_1_area_entered(area: Area2D) -> void:
	area.get_parent().assign_role_one.rpc()


func _on_area_2_area_entered(area: Area2D) -> void:
	area.get_parent().assign_role_two.rpc()
