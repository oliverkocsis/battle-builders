class_name BuildingDefinition
extends Resource

## Something the player can build: a wall or a floor.
##
## Each one is a .tres file in the data folder. Open one in the Inspector to
## change its name, its price or which tile it puts in the world. To add a
## new kind of block, duplicate a .tres file, change it, and add it to the
## Buildings list on the ConstructionController in game.tscn.
##
## Whether a building is solid is decided by its tile, not here: open
## data/construction_tileset.tres and look at the tile's collision shape.
## Walls have one, so nothing can walk through them. The floor has none.

## Unique identifier, used in save files. Never change it once players have
## saved games. The name on screen can change freely.
@export var id: String

## Name shown in the game: "Wooden Wall".
@export var display_name: String

## The picture on the building menu button.
@export var icon: Texture2D

## Which material it costs: drag a resource .tres file here.
@export var cost_material: ResourceType

## How many of that material it costs. You get them all back when you
## take it down again.
@export_range(0, 99) var cost_amount: int = 1

## Which tile it puts on the ConstructionLayer, as (column, row) in
## assets/environments/construction_tiles.png.
@export var tile_atlas_coords: Vector2i = Vector2i.ZERO


func _to_string() -> String:
	return display_name
