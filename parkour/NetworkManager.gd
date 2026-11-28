extends Node

var players = {}

func print_server(msg: String) -> void:
	print("Server: " + msg)
func print_client(msg: String) -> void:
	print("Client " + str(multiplayer.get_unique_id()) + ": " + msg)
	
func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	
func _on_peer_connected(peer_id: int) -> void:
	print_client("🔗 Peer " + str(peer_id) + " joined.")
func _on_peer_disconnected(peer_id: int) -> void:
	print_client("⛓️‍💥 Peer " + str(peer_id) + " left.")
func _on_connected_to_server() -> void:
	print_client("🔌 Connected to server.")
	var id = multiplayer.get_unique_id()
	players[id] = {"id": id}
func _on_connection_failed() -> void:
	print_client("❌ Connection to server failed.")
func _on_server_disconnected() -> void:
	print_client("⛓️‍💥 Server disconnected.")
	load_game_scene("res://scenes/main_menu/main_menu.tscn")
	multiplayer.multiplayer_peer = null

func create_server(port: int) -> void:
	var peer = ENetMultiplayerPeer.new()
	var res = peer.create_server(port)
	print_server("⚙️ Creating server...")
	if res == OK:
		print_server("✅ Created server!")
	else:
		print_server("❌ Error in creating server.")
		
	multiplayer.multiplayer_peer = peer
	
	players[1] = {"id": 1}
	
	load_game_scene("res://scenes/misc/test.tscn")
	
func join_server(address: String, port: int) -> void:
	var peer = ENetMultiplayerPeer.new()
	var res = peer.create_client(address, port)
	print_client("Creating peer...")
	if res == OK:
		print_client("✅ Created peer!")
	else:
		print_client("❌ Error in creating peer.")
		
	multiplayer.multiplayer_peer = peer
	
	load_game_scene("res://scenes/misc/test.tscn")
	
func load_game_scene(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)
