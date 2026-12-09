extends SceneTree

const SESSIONS := preload("res://scenes/server/game_sessions.gd")


func _initialize() -> void:
	call_deferred("_start")


func _start() -> void:
	var relay := root.get_node("MultiplayerRelay")
	var sessions := SESSIONS.new()
	sessions.relay = relay
	var port := 9000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.trim_prefix("--port=").to_int()
		elif arg.begins_with("--world-directory="):
			sessions.save_directory = arg.trim_prefix("--world-directory=")
	root.add_child(sessions)
	var error := sessions.start()
	if error != OK:
		printerr("Could not load saved worlds: ", error)
		quit(1)
		return

	var peer := WebSocketMultiplayerPeer.new()
	peer.outbound_buffer_size = 4 * 1024 * 1024
	error = peer.create_server(port, "127.0.0.1")
	if error != OK:
		printerr("Relay failed to start on port ", port, ": ", error)
		quit(1)
		return
	relay.host = sessions
	var api := get_multiplayer() as SceneMultiplayer
	# All traffic goes through the host, which fans out only to room members.
	api.server_relay = false
	api.peer_connected.connect(func(id: int) -> void:
		peer.get_peer(id).heartbeat_interval = 15.0
	)
	api.multiplayer_peer = peer
	print("Battle Builders relay listening on port ", port)
