extends SceneTree

## Headless multiplayer relay for BB-032 (session management).
##
## This is the "server" peer in Godot's high-level multiplayer model.
## Players' Web exports connect to it as WebSocketMultiplayerPeer clients;
## Godot's MultiplayerAPI then takes care of routing RPCs between them.
## There is no game logic here yet — that lands with BB-033 onward.
##
## Run it with:
##   godot --headless --path . --script scenes/server/relay_server.gd

const PORT: int = 9000


func _initialize() -> void:
	var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	var err: Error = peer.create_server(PORT)
	if err != OK:
		print("Relay failed to start on port ", PORT, ": ", err)
		quit(1)
		return

	get_multiplayer().multiplayer_peer = peer
	get_multiplayer().peer_connected.connect(_on_peer_connected)
	get_multiplayer().peer_disconnected.connect(_on_peer_disconnected)
	print("Battle Builders relay listening on port ", PORT)


func _on_peer_connected(id: int) -> void:
	print("Player joined: peer ", id)


func _on_peer_disconnected(id: int) -> void:
	print("Player left: peer ", id)
