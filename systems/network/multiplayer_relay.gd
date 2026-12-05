extends Node

## Connects the game to the Battle Builders multiplayer relay (BB-032).
##
## The relay is a small always-on Compute Engine VM acting as the server
## peer in Godot's high-level multiplayer model; every player's Web export
## connects to it as a WebSocketMultiplayerPeer client. See
## scenes/server/relay_server.gd for the server side that runs on the VM.

signal connected
signal connection_failed
signal disconnected
signal player_joined(id: int)
signal player_left(id: int)

## Hostname for the "bb-relay" VM in the battle-builders-3669 GCP project
## (us-central1-a), connected to over TLS. An nginx reverse proxy on the VM
## terminates wss:// and forwards to the plain WebSocketMultiplayerPeer
## server on localhost:9000 (see scenes/server/relay_server.gd) — browsers
## loading the game over https:// cannot open a plain ws:// connection
## (mixed content), so the relay must be reached as wss://.
const RELAY_URL: String = "wss://relay.battlebuilders.nl"


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

	# Only connect automatically in the real Web build players use, or when
	# explicitly asked for (e.g. `godot --path . -- --connect-relay`) while
	# testing multiplayer locally. Smoke tests load the game scene too, and
	# must stay offline and deterministic.
	if OS.has_feature("web") or "--connect-relay" in OS.get_cmdline_user_args():
		connect_to_relay()


func connect_to_relay() -> void:
	var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	var err: Error = peer.create_client(RELAY_URL)
	if err != OK:
		print("Could not start relay connection: ", err)
		connection_failed.emit()
		return
	multiplayer.multiplayer_peer = peer


func _on_connected() -> void:
	print("Connected to relay as peer ", multiplayer.get_unique_id())
	connected.emit()


func _on_connection_failed() -> void:
	print("Failed to connect to relay")
	multiplayer.multiplayer_peer = null
	connection_failed.emit()


func _on_server_disconnected() -> void:
	print("Disconnected from relay")
	multiplayer.multiplayer_peer = null
	disconnected.emit()


func _on_peer_connected(id: int) -> void:
	print("Player joined: peer ", id)
	player_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	print("Player left: peer ", id)
	player_left.emit(id)
