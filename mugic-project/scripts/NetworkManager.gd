class_name NetworkManager
extends Node

signal player_disconnected
signal player_connected

var room_info : Dictionary
var broadcaster : PacketPeerUDP
var listener : PacketPeerUDP
var enet_peer = ENetMultiplayerPeer.new()

var broadcast_timer : Timer
@export var broadcast_interval = 1.0
const BROADCASTPORT : int = 4334 # broadcast and listen happen on the same port
const MULTIPLAYERPORT : int = 4335
var found_rooms : Array # ex room. {"ip": "192.169.1.10", "code": "YDX-EHA", "players": 1}
var broadcast_address : String
var num_players : int = 0 # to block people joining the same room

# Player info
enum {HOST, GUEST}
var role ## either HOST or GUEST
var player_id

# Called when the node enters the scene tree for the first time.
#func _ready() -> void:
	#pass # Replace with function body.

# TODO: rpc, multiplayer synchronizer, multiplayer spawner
# TODO: for some reason the peer_connected and disconnected signals are never firing

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	# check for packets and process them
	if listener and listener.get_available_packet_count() > 0:
		var room = {}
		var ip = listener.get_packet_ip()
		room["ip"] = ip
		var data = listener.get_packet().get_string_from_ascii()
		var info = JSON.parse_string(data)
		
		# DEBUG TODO delete
		print("RECEIVED PACKET: ", info)
		
		# check if packet exists is actually for the game
		if info != null and info.has("code") and info.has("players"): 
			room["code"] = info["code"]
			room["players"] = info["players"]
			# Check if room was already found and update player count
			for existing_room in found_rooms:
				if existing_room["code"] == room["code"]:
					existing_room["players"] = room["players"]
					existing_room["ip"] = room["ip"]
				# If not found, add room to found_rooms
				else: found_rooms.push_back(room)
			if found_rooms.size() == 0: found_rooms.push_back(room)
			print(found_rooms)

## Returns local IP of computer as a String. Returns empty string if fail
static func get_local_ip() -> String:
	var ip_address : String
	# Take the first standard-format LAN IPv4 address in local addresses
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			ip_address = address
		elif address.begins_with("172."):
			var second = int(address.split(".")[1])
			if 16 <= second and second <= 31:
				ip_address = address
	
	print("IP address: ", ip_address)
	return ip_address

## Creates and starts timer, which will call start_broadcast() upon timeout. Called by set_up_broadcast()
func _start_broadcast_timer():
	# Make broadcast timer
	broadcast_timer = Timer.new()
	add_child(broadcast_timer)
	broadcast_timer.one_shot = false
	broadcast_timer.autostart = false
	broadcast_timer.wait_time = broadcast_interval
	# Connect to handler and start the timer
	broadcast_timer.timeout.connect(start_broadcast)
	broadcast_timer.start()

## Called by create_room when player wants to host. Finds and sets broadcast_address
## binds broadcaster to BROADCASTPORT, and starts the broadcast timer. Returns OK if successful, FAILED if
## no valid local LAN IPv4 address was found or if failed to bind to port.
func set_up_broadcast(code : String) -> Error:
	print("Setting up broadcast")
	# Set info to be broadcast
	room_info["code"] = code
	room_info["players"] = num_players
	# Set up broadcasting port and destination
	broadcaster = PacketPeerUDP.new()
	broadcaster.set_broadcast_enabled(true)
	var ip_nums : Array = get_local_ip().split(".")
	if ip_nums.size() == 4:
		broadcast_address = ip_nums[0] + "." + ip_nums[1] + "." + ip_nums[2] + "." + "255"
	else:
		print("Error: No valid local IP found. This may be from being connected to a public network.")
		return FAILED
	broadcaster.set_dest_address(broadcast_address, BROADCASTPORT)
	var result = broadcaster.bind(BROADCASTPORT)
	if result == OK:
		print("Broadcaster successfully binded to broadcast port " + str(BROADCASTPORT))
		print("Broadcast timer starts now")
		_start_broadcast_timer()
		return OK
	else:
		print("Broadcaster failed to bind to broadcast port " + str(BROADCASTPORT)
		+ ". Other applications may currently using this port.")
		return FAILED

## Called automatically when broadcast timer times out. Starts broadcasting room_info
func start_broadcast():
	print("Broadcasting on address " + broadcast_address)
	# Update room info then format and send it
	room_info["players"] = num_players
	var data = JSON.stringify(room_info)
	var packet = data.to_ascii_buffer()
	broadcaster.put_packet(packet)

## Called when user wants to join a room. Creates a listener and binds to the BROADCASTPORT
func set_up_listening():
	listener = PacketPeerUDP.new()
	var result = listener.bind(BROADCASTPORT)
	if result == OK:
		print("Listener successfully binded to listen port " + str(BROADCASTPORT))
	else:
		print("Listener failed to bind to listen port " + str(BROADCASTPORT)
		+ ". Other applications may currently using this port.")

## Call this to stop listening
func clean_up_listen():
	if listener:
		"Cleaning up listening"
		listener.close()

## Call this to stop broadcasting
func clean_up_broadcast():
	"Cleaning up broadcasting"
	if broadcaster:
		broadcaster.close()
		broadcast_timer.stop()
		broadcast_timer.queue_free()
	
func clean():
	if broadcaster != null: 
		clean_up_broadcast()
	if listener != null:
		clean_up_listen()

## Generates and returns a random code with the format XXX-XXX, where each X is
## a random uppercase letter
static func generate_code() -> String:
	var letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var code = letters[randi_range(0,25)] + letters[randi_range(0,25)] + letters[randi_range(0,25)] + "-" + letters[randi_range(0,25)] + letters[randi_range(0,25)] + letters[randi_range(0,25)]
	return code

# TODO: call this when host wants to host
## Generates code, sets up broadcast and multiplayer signals, returns room code
func create_room() -> String:
	var code = generate_code()
	set_up_broadcast(code)
	# TODO: enet peer stuff here
	enet_peer.create_server(MULTIPLAYERPORT)
	multiplayer.multiplayer_peer = enet_peer
	multiplayer.peer_connected.connect(_on_connect)
	multiplayer.peer_disconnected.connect(_on_disconnect)
	role = HOST
	num_players = 1
	
	# Spawn in the current player or get their information
	player_id = multiplayer.get_unique_id()
	return code

# TODO: call this after pressing client's join screen button
func join_room(code : String) -> Error:
	var uppercase_code = code.to_upper()
	# check code against all found room codes and get matching IP
	for room in found_rooms:
		if uppercase_code == room["code"]:
			# check that player count is still 1
			if room["players"] > 1:
				print("Room already has ", room["players"], "players. Cannot connect.")
				return FAILED
			var result = enet_peer.create_client(room["ip"], MULTIPLAYERPORT)
			multiplayer.multiplayer_peer = enet_peer
			role = GUEST
			if result != OK:
				print("Error: ", result)
				return FAILED
			else:
				print("Successful creation of client on ip ", room["ip"])
				print(found_rooms)
				return OK
	print("No matching room found. Re-enter code or check that you're connected to the same network.")
	return FAILED

func _on_connect(id):
	# TODO: Once a peer connects, spawn them in and adjust player count
	increase_player_count()
	print("Player has connected")
	player_connected.emit()

func _on_disconnect(id):
	decrease_player_count()
	print("Player has disconnected")
	player_disconnected.emit()

## Increments player count for room. For when a player connects to the host.
func increase_player_count():
	num_players += 1
## Decrements player count for room. For when a player disconnects.
func decrease_player_count():
	num_players -= 1

func _exit_tree() -> void:
	clean()
