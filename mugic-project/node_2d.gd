extends Node2D

var bluetooth_manager: BluetoothManager
var target_device_name = "muba4fb6" # this is Tracy's mugic as default
var found_devices = [] # ble keeps track of discovered devices, don't need this
var target_device_info = {}
var target_device
const MUGIC_SERVICE = "00005501-0000-1000-8000-00805f9b34fb"
const DATA_CHARACTERISTIC = "0000113b-0000-1000-8000-00805f9b34fb"

func _ready():
	bluetooth_manager = BluetoothManager.new()
	add_child(bluetooth_manager)

	bluetooth_manager.adapter_initialized.connect(_on_initialized)
	bluetooth_manager.device_discovered.connect(_on_device_found)
	bluetooth_manager.scan_stopped.connect(_on_scan_done)
	bluetooth_manager.ble_event.connect(_on_ble_event)

	bluetooth_manager.initialize()

func _on_initialized(success: bool, error: String):
	print("Bluetooth initialized: ", success, " | Error: ", error)
	if success:
		bluetooth_manager.start_scan(10.0)

func _on_device_found(info: Dictionary):
	var name: String = info.get("name") if info.get("name") != null else ""
	print("Found device: " + name + ", at address " + info.get("address"))
	found_devices.append(info)
	$RichTextLabel.text += "\n" + name;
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
		device.connect_async()

func _on_services_found(services: Array):
	print("Services Found.")
	target_device.subscribe_characteristic(MUGIC_SERVICE, DATA_CHARACTERISTIC)
	

func _on_ble_event(event: Dictionary) -> void:
	# React to getting data
	if (event.operation == "notification" and event.phase == "received"):
		print("Raw data: ")
		print(event.data.hex_encode())
		print("parsed data: ")
		print(parse_osc(event.data))

func _on_connected():
	if (target_device):
		print("Device connected!")
		# Connect to relevant methods
		target_device.services_discovered.connect(_on_services_found)
		# target_device.connected.connect(_on_sensor_connected)
		# target_device.characteristic_notified.connect(_on_something_update)
		# Discover services
		target_device.discover_services()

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

# mine own funcs

# When "SCAN" button is pressed, restarts scan
# Note: scan doesn't re-trigger
# "device found" if already found from before
func _on_enter_device_name() -> void:
	print("Button pressed, looking for target")
	target_device_name = $TextEdit.text
	for device in found_devices:
		if (device.get("name") == target_device_name):
			bluetooth_manager.stop_scan()
			target_device = bluetooth_manager.get_or_create_device(device.get("address"))
			connect_to_target(device.get("address"))
			target_device_info = device
			print(device)
			return
	bluetooth_manager.start_scan(10.0)
			
