class_name ResourceType
extends Resource

## Defines a game material: wood, stone, soil.
##
## Each material is one .tres file in the data folder. Open one in the
## Inspector to change its name, picture or how many fit in one slot.
## Making a new material is as simple as duplicating a .tres file.

## Unique identifier for this material. Used in save files, so never change
## it once players have saved games. The name on screen can change freely.
@export var id: String

## Name shown in the game: "Wood", "Stone", "Soil".
@export var display_name: String

## Short description: "Used for building wooden structures."
@export var description: String

## The small picture shown in the HUD.
@export var icon: Texture2D

## Maximum number that can stack in one inventory slot.
@export var stack_limit: int = 99


func _to_string() -> String:
	return display_name
