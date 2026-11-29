extends Node2D

## The main game scene.
##
## Puts the player at the map's spawn marker when the game starts.
## Keeping the spawn point as a Marker2D in the map scene means it can be
## dragged to a new place in the editor without touching any code.

@onready var player: Player = $Player
@onready var spawn_point: Marker2D = $VillageMap/PlayerSpawn


func _ready() -> void:
	player.global_position = spawn_point.global_position
