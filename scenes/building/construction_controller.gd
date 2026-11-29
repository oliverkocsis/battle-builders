class_name ConstructionController
extends Node2D

## Lets the player build walls and floors, and take them down again.
##
## How it works, step by step:
##   1. Press Bouw (B on a keyboard) to choose what to build. Every press
##      picks the next one: wooden wall, stone wall, wooden floor, and then
##      nothing again.
##   2. Walk to where you want it and turn to face that way: left, right, up
##      or down. The tile right in front of the player lights up.
##   3. The square is green when you can build there and red with a cross
##      when you can't.
##   4. Press Zet (Z) to put it down. The materials come out of your
##      backpack.
##   5. To take a block down, face it and press Pak (E), the same button
##      that collects from trees. You get all the materials back.
##
## Walls and floors are tiles on the map's ConstructionLayer, not separate
## scenes. A map can hold thousands of tiles without slowing down, and a
## wall tile is solid because its tile has a collision shape.

## The reasons a tile can or cannot be used. check_build() and
## check_dismantle() answer with one of these.
enum Check {
	OK,
	NOTHING_SELECTED,
	TOO_FAR,
	PROTECTED,
	BAD_GROUND,
	OCCUPIED,
	IN_THE_WAY,
	NOT_ENOUGH_MATERIAL,
	NOTHING_THERE,
	NOT_YOURS,
	BACKPACK_FULL,
}

## The player who builds. Their position, facing and backpack are used.
@export var player: Player

## The map's ground. You can only build on some kinds of ground.
@export var ground_layer: TileMapLayer

## Where walls and floors go.
@export var construction_layer: TileMapLayer

## Everything the player can build, in the order Bouw goes through them.
## Drag a building .tres file here to add one.
@export var buildings: Array[BuildingDefinition] = []

## Kinds of ground you may build on. These are the "terrain_type" names
## in data/terrain_tileset.tres.
@export var buildable_ground: PackedStringArray = ["grass", "soil", "path"]

## Things that stop a wall being built on top of them: the player, enemies,
## and trees and rocks.
@export_flags_2d_physics var walls_blocked_by: int = 1 | 4 | 16

## Things that stop a floor being built on top of them. You may build a
## floor under your own feet, but not under a tree.
@export_flags_2d_physics var floors_blocked_by: int = 16

## How far the player's body reaches from its middle, in pixels. A new
## block goes on the first tile beyond that, so it never lands on the
## player's own toes. The player's collision circle has a radius of 7.
@export var body_clearance: float = 8.0

## Emitted when Bouw chooses something else (or nothing).
signal selection_changed

## Emitted when something is built.
signal built(building: BuildingDefinition, cell: Vector2i)

## Emitted when something is taken down.
signal dismantled(building: BuildingDefinition, cell: Vector2i)

## Emitted whenever a tile changes. Enemies will use this to find a new way
## around walls, and saving will use it to remember the world.
signal construction_changed(cell: Vector2i)

## Emitted when the player tries something that is not allowed, with a
## message to show on screen.
signal action_refused(message: String)

## What Zet will put down, or null when nothing is chosen.
var selected_building: BuildingDefinition = null

## The tile in front of the player, where the next block goes.
var target_cell: Vector2i = Vector2i.ZERO

## Every tile the player built, and what is on it. Only these can be taken
## down: walls drawn by the map maker in the editor stay put.
var player_built: Dictionary[Vector2i, BuildingDefinition] = {}

@onready var highlight: CellHighlight = $CellHighlight


func _ready() -> void:
	highlight.visible = false
	highlight.tile_size = construction_layer.tile_set.tile_size.x


## Keeps the square in front of the player up to date.
##
## - A block you built is right in front: an orange square, because Pak
##   will take it down.
## - Something is chosen with Bouw: a see-through block, green if Zet can
##   put it there and red with a cross if not.
## - Otherwise there is no square.
func _process(_delta: float) -> void:
	target_cell = get_cell_in_front_of_player()
	highlight.global_position = cell_to_world(target_cell)

	if player_built.has(target_cell):
		highlight.visible = true
		highlight.is_dismantling = true
		highlight.is_valid = check_dismantle(target_cell) == Check.OK
	elif selected_building != null:
		highlight.visible = true
		highlight.is_dismantling = false
		highlight.is_valid = check_build(selected_building, target_cell) == Check.OK
	else:
		highlight.visible = false


# -------------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("choose_building"):
		choose_next_building()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("place_building"):
		place_in_front()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- choosing

## Picks the next building in the list. After the last one comes nothing,
## and after nothing the first one again.
func choose_next_building() -> void:
	var index := buildings.find(selected_building)  # -1 when nothing is chosen
	if index + 1 < buildings.size():
		select_building(buildings[index + 1])
	else:
		select_building(null)


## Chooses what Zet puts down. null means nothing.
func select_building(building: BuildingDefinition) -> void:
	selected_building = building
	_update_ghost()
	# Show the no-build zones only while something is chosen.
	for zone in get_tree().get_nodes_in_group("protected_zones"):
		zone.visible = building != null
	selection_changed.emit()


func _update_ghost() -> void:
	if selected_building == null:
		highlight.set_ghost(null, Rect2())
		return
	var source := _atlas_source()
	var region := source.get_tile_texture_region(selected_building.tile_atlas_coords)
	highlight.set_ghost(source.texture, Rect2(region))


# ------------------------------------------------------------------- aiming

## The first tile in front of the player, in the direction they face:
## left, right, up or down.
##
## Standing near the edge of a tile, the tile next door can be under the
## player's toes, so a new block goes one tile further instead. But if
## something is already built right next to the player, that is the one
## aimed at, so walking up to a wall lets you take it down.
func get_cell_in_front_of_player() -> Vector2i:
	var direction := player.get_facing_direction()
	var next_to := world_to_cell(player.global_position) + direction
	if construction_layer.get_cell_source_id(next_to) != -1:
		return next_to
	var toes := player.global_position + Vector2(direction) * body_clearance
	if world_to_cell(toes) == next_to:
		return next_to + direction
	return next_to


func world_to_cell(world_position: Vector2) -> Vector2i:
	return construction_layer.local_to_map(construction_layer.to_local(world_position))


## The middle of a tile, in world pixels.
func cell_to_world(cell: Vector2i) -> Vector2:
	return construction_layer.to_global(construction_layer.map_to_local(cell))


# ------------------------------------------------------------------ actions

## Zet: puts the chosen building on the tile in front of the player.
func place_in_front() -> bool:
	return try_build(selected_building, get_cell_in_front_of_player())


## True if a block the player built is right in front of them.
func has_own_block_in_front() -> bool:
	return player_built.has(get_cell_in_front_of_player())


## Pak, on a block you built: takes it down. Returns false when there is
## no such block in front, so the player collects from a tree instead.
func take_down_in_front() -> bool:
	if not has_own_block_in_front():
		return false
	try_dismantle(get_cell_in_front_of_player())
	return true


## Builds something on a tile if every rule allows it. Nothing is paid and
## nothing changes when a rule says no.
func try_build(building: BuildingDefinition, cell: Vector2i) -> bool:
	var result := check_build(building, cell)
	if result != Check.OK:
		action_refused.emit(describe(result, building))
		return false

	player.inventory.consume(building.cost_material, building.cost_amount)
	construction_layer.set_cell(cell, 0, building.tile_atlas_coords)
	player_built[cell] = building
	built.emit(building, cell)
	construction_changed.emit(cell)
	return true


## Takes down something the player built and gives the materials back.
func try_dismantle(cell: Vector2i) -> bool:
	var result := check_dismantle(cell)
	if result != Check.OK:
		action_refused.emit(describe(result, player_built.get(cell)))
		return false

	var building: BuildingDefinition = player_built[cell]
	construction_layer.erase_cell(cell)
	player_built.erase(cell)
	player.inventory.add_items(building.cost_material, building.cost_amount)
	dismantled.emit(building, cell)
	construction_changed.emit(cell)
	return true


# ------------------------------------------------------------------- rules

## Checks every building rule for one tile. Returns Check.OK when building
## is allowed, or the first rule that says no.
func check_build(building: BuildingDefinition, cell: Vector2i) -> Check:
	if building == null:
		return Check.NOTHING_SELECTED
	if not is_in_reach(cell):
		return Check.TOO_FAR
	if is_protected(cell):
		return Check.PROTECTED
	if not is_buildable_ground(cell):
		return Check.BAD_GROUND
	if construction_layer.get_cell_source_id(cell) != -1:
		return Check.OCCUPIED
	if is_something_in_the_way(building, cell):
		return Check.IN_THE_WAY
	if not player.inventory.has_enough(building.cost_material, building.cost_amount):
		return Check.NOT_ENOUGH_MATERIAL
	return Check.OK


## Checks whether the player may take down what is on a tile.
func check_dismantle(cell: Vector2i) -> Check:
	if not is_in_reach(cell):
		return Check.TOO_FAR
	if construction_layer.get_cell_source_id(cell) == -1:
		return Check.NOTHING_THERE
	if not player_built.has(cell):
		return Check.NOT_YOURS
	var building: BuildingDefinition = player_built[cell]
	if not player.inventory.can_fit(building.cost_material, building.cost_amount):
		return Check.BACKPACK_FULL
	return Check.OK


## True if the middle of the tile is within the player's construction range.
func is_in_reach(cell: Vector2i) -> bool:
	return player.global_position.distance_to(cell_to_world(cell)) <= player.construction_range


## True if the tile is inside a ProtectedZone, such as the player spawn.
func is_protected(cell: Vector2i) -> bool:
	var middle := cell_to_world(cell)
	for zone in get_tree().get_nodes_in_group("protected_zones"):
		if zone is ProtectedZone and zone.contains_point(middle):
			return true
	return false


## True if the ground on this tile is a kind you may build on.
func is_buildable_ground(cell: Vector2i) -> bool:
	var ground := ground_layer.get_cell_tile_data(cell)
	if ground == null:
		return false
	return String(ground.get_custom_data("terrain_type")) in buildable_ground


## True if a character, tree or rock is standing on the tile.
func is_something_in_the_way(building: BuildingDefinition, cell: Vector2i) -> bool:
	var box := RectangleShape2D.new()
	# A little smaller than the tile, so something standing next to the tile
	# and only just touching its edge does not count.
	box.size = Vector2(construction_layer.tile_set.tile_size) - Vector2(2, 2)

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, cell_to_world(cell))
	query.collision_mask = walls_blocked_by if is_solid(building) else floors_blocked_by
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## True if this building's tile has a collision shape, like a wall.
func is_solid(building: BuildingDefinition) -> bool:
	var tile := _atlas_source().get_tile_data(building.tile_atlas_coords, 0)
	return tile != null and tile.get_collision_polygons_count(0) > 0


## The message shown on screen when a rule says no. Change the words here.
func describe(result: Check, building: BuildingDefinition = null) -> String:
	match result:
		Check.NOTHING_SELECTED:
			return "Kies eerst iets met Bouw."
		Check.TOO_FAR:
			return "Dat is te ver weg."
		Check.PROTECTED:
			return "Hier mag je niet bouwen."
		Check.BAD_GROUND:
			return "Op deze grond kun je niet bouwen."
		Check.OCCUPIED:
			return "Hier staat al iets."
		Check.IN_THE_WAY:
			return "Er staat iets in de weg."
		Check.NOT_ENOUGH_MATERIAL:
			return "Je hebt %d %s nodig." % [
				building.cost_amount, building.cost_material.display_name.to_lower()]
		Check.NOTHING_THERE:
			return "Hier staat niets om af te breken."
		Check.NOT_YOURS:
			return "Je kunt alleen afbreken wat je zelf hebt gebouwd."
		Check.BACKPACK_FULL:
			return "Je rugzak is vol!"
	return ""


func _atlas_source() -> TileSetAtlasSource:
	return construction_layer.tile_set.get_source(0) as TileSetAtlasSource
