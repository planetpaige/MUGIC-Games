class_name NetworkManager
extends Node


var room_info : Dictionary
var broadcaster : PacketPeerUDP
var listener : PacketPeerUDP

var broadcast_timer : Timer
@export var broadcast_interval = 1.0
const LISTENPORT : int = 4333
const BROADCASTPORT : int = 4334
const JOINPORT : int = 4335
var found_rooms : Array
# TODO: set this to host's broadcast address
var broadcast_address : String = "192.168.1.255"

# Called when the node enters the scene tree for the first time.
#func _ready() -> void:
	#pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	# check for packets and process them
	if listener and listener.get_available_packet_count() > 0:
		var room = {}
		# TODO: put the parsing into a try/catch block
		room["ip"] = listener.get_packet_ip()
		var data = listener.get_packet().get_string_from_ascii()
		var info = JSON.parse_string(data)
		if info != null: 
			room["code"] = info["code"]
		# Check if room was already found
		for r in found_rooms:
			if r["code"] == room["code"]:
				return
		# If not found, add room to found_rooms
		found_rooms.push_back(room)

static func get_local_ip() -> String:
	var ip_address :String

	# TODO: test this on mac and maybe linux
	# OS.get_environment supposedly won't work for Mac but we shall see....
	if OS.has_feature("windows"):
		if OS.has_environment("COMPUTERNAME"):	
			ip_address =  IP.resolve_hostname(str(OS.get_environment("COMPUTERNAME")),IP.TYPE_IPV4)
	elif OS.has_feature("linux"):
		if OS.has_environment("HOSTNAME"):
			ip_address =  IP.resolve_hostname(str(OS.get_environment("HOSTNAME")),IP.TYPE_IPV4)
	elif OS.has_feature("macos"):
		if OS.has_environment("HOSTNAME"):
			ip_address =  IP.resolve_hostname(str(OS.get_environment("HOSTNAME")),IP.TYPE_IPV4)
	elif OS.has_feature("x11"):
		if OS.has_environment("HOSTNAME"):
			ip_address =  IP.resolve_hostname(str(OS.get_environment("HOSTNAME")),IP.TYPE_IPV4)
	
	# other method: Take the first standard-format LAN IPv4 address in local addresses
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			print("method2: ", address)
		elif address.begins_with("172."):
			var second = int(address.split(".")[1])
			if 16 <= second and second <= 31:
				print("method2: ", address)
	
	print("Method1: ", ip_address)
	print("all addresses: ", IP.get_local_addresses())
	return ip_address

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

# Called by create_room when player wants to host
func set_up_broadcast(code : String):
	# Set info to be broadcast
	room_info["code"] = code
	# Set up broadcasting port and destination
	broadcaster = PacketPeerUDP.new()
	broadcaster.set_broadcast_enabled(true)
	broadcaster.set_dest_address(broadcast_address, BROADCASTPORT)
	var result = broadcaster.bind(BROADCASTPORT)
	if result == OK:
		print("Broadcaster successfully binded to broadcast port " + str(BROADCASTPORT))
		_start_broadcast_timer()
	else:
		print("Broadcaster failed to bind to broadcast port " + str(BROADCASTPORT)
		+ ". Other applications may currently using this port.")

# Called automatically when broadcast timer times out
func start_broadcast():
	# Update room info then format and send it
	var data = JSON.stringify(room_info)
	var packet = data.to_ascii_buffer()
	broadcaster.put_packet(packet)

# called when user wants to join a room
func set_up_listening():
	listener = PacketPeerUDP.new()
	var result = listener.bind(LISTENPORT)
	if result == OK:
		print("Listener successfully binded to listen port " + str(BROADCASTPORT))
		_start_broadcast_timer()
	else:
		print("Listener failed to bind to listen port " + str(BROADCASTPORT)
		+ ". Other applications may currently using this port.")

# Call this to stop listening
func clean_up_listen():
	listener.close()

# Call this to stop broadcasting
func clean_up_broadcast():
	broadcaster.close()
	broadcast_timer.stop()
	
func clean():
	if broadcaster != null: 
		clean_up_broadcast()
	if listener != null:
		clean_up_listen()

# TODO: call this when host wants to host
func create_room():
	var code = "IXK-SLD"
	set_up_broadcast(code)
	# TODO: enet peer stuff here
	pass

# TODO: call this in client's join screen button
func join_room(ip : String):
	# TODO: enet peer stuff here
	pass

func _exit_tree() -> void:
	clean()
