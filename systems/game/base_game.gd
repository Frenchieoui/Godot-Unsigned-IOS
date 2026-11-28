class_name BaseGame
extends Node

@export var player_scene: PackedScene
@export var player_spawner: MultiplayerSpawner
@export var player_container: Node3D
@export var player_spawn_points: Node3D

func _ready():
	player_spawner.spawn_function = make_player
	
	if not multiplayer.is_server():
		return
	for peer_id in NetworkManager.players:
		add_player(peer_id)
	multiplayer.peer_connected.connect(add_player)
	multiplayer.peer_disconnected.connect(remove_player)

func add_player(id: int) -> void:
	player_spawner.spawn({
		"id": id,
		"spawn_point": randi_range(0, player_spawn_points.get_child_count() - 1)
	})

func remove_player(id: int) -> void:
	var player = player_container.get_node_or_null(str(id))
	if player != null:
		player.queue_free()

func make_player(data: Dictionary) -> Node:
	var player = player_scene.instantiate()
	player.name = str(data["id"])
	player.transform = player_spawn_points.get_child(data["spawn_point"]).transform
	player.position.y += 1
	player.set("tag_text", "Client " + str(data["id"]))
	return player
