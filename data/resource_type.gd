class_name ResourceType
extends Resource

## Defines a game resource: wood, stone, soil.
##
## Resources are stackable items. Each ResourceType defines:
## - A unique name and ID
## - Display name and description (for the UI)
## - How many items can stack in one inventory slot

## Unique identifier for this resource type. Used in saves and lookups.
@export var id: String

## Name shown in the UI: "Wood", "Stone", "Soil".
@export var display_name: String

## Short description: "Used for building wooden structures."
@export var description: String

## Maximum number of items that can stack in one inventory slot.
@export var stack_limit: int = 99

func _to_string() -> String:
	return display_name
