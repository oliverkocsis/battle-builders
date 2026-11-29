class_name ConstructionController
extends Node2D

## Lets the player build walls and floors, and take them down again.
##
## How it works, step by step:
##   1. Press B (or the Build button) to start building.
##   2. A square shows which tile you are aiming at: the tile under the
##      mouse, or on a tablet the tile in front of the player.
##   3. The square is green when you can build there and red with a cross
##      when you can't.
##   4. Click, or tap a tile with your finger, to build there. The materials
##      come out of your backpack.
##   5. Choose "Take down" in the menu to remove something you built. You
##      get all the materials back.
##   6. Right-click, tap with two fingers, press Stop or press B again to
##      stop building.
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

## What a tap or click does while building.
enum Mode {
	BUILD,     ## Put the selected building down.
	DISMANTLE, ## Take a building down and get the materials back.
}

## The player who builds. Their position, range and backpack are used.
@export var player: Player

## The map's ground. You can only build on some kinds of ground.
@export var ground_layer: TileMapLayer

## Where walls and floors go.
@export var construction_layer: TileMapLayer

## Everything the player can build. Each one becomes a button in the
## building menu, in this order. Drag a building .tres file here to add one.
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

## The on-screen tablet controls. A tap on one of their buttons must not
## also build something underneath it.
@export var touch_controls: TouchControls

## How far a finger may slide and still count as a tap, in pixels.
@export var tap_slop: float = 24.0

## Emitted when building starts or stops.
signal building_changed(active: bool)

## Emitted when a different building, or Take down, is chosen.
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

## True while the player is building.
var is_active: bool = false

## Whether a tap builds or takes down.
var mode: Mode = Mode.BUILD

## What will be built next.
var selected_building: BuildingDefinition = null

## The tile the player is aiming at right now.
var target_cell: Vector2i = Vector2i.ZERO

## Every tile the player built, and what is on it. Only these can be taken
## down: walls drawn by the map maker in the editor stay put.
var player_built: Dictionary[Vector2i, BuildingDefinition] = {}

## True after the mouse moves: aim at the mouse. False after a touch: aim
## at the tile in front of the player.
var _aim_with_mouse: bool = false

## Fingers that are touching the world right now, and where each started.
var _touches: Dictionary[int, Vector2] = {}

@onready var highlight: CellHighlight = $CellHighlight


func _ready() -> void:
	highlight.visible = false
	highlight.tile_size = construction_layer.tile_set.tile_size.x
	if not buildings.is_empty():
		select_building(buildings[0])


func _process(_delta: float) -> void:
	if not is_active:
		return
	target_cell = get_aimed_cell()
	highlight.global_position = cell_to_world(target_cell)
	highlight.is_dismantling = mode == Mode.DISMANTLE
	if mode == Mode.BUILD:
		highlight.is_valid = check_build(selected_building, target_cell) == Check.OK
	else:
		highlight.is_valid = check_dismantle(target_cell) == Check.OK


# ---------------------------------------------------------------- switching

## Starts or stops building.
func set_active(active: bool) -> void:
	if active == is_active:
		return
	is_active = active
	highlight.visible = active
	_touches.clear()
	# Show the no-build zones only while building.
	for zone in get_tree().get_nodes_in_group("protected_zones"):
		zone.visible = active
	building_changed.emit(active)


func toggle() -> void:
	set_active(not is_active)


## Chooses what to build next.
func select_building(building: BuildingDefinition) -> void:
	selected_building = building
	mode = Mode.BUILD
	_update_ghost()
	selection_changed.emit()


## Switches to taking buildings down.
func select_dismantle() -> void:
	mode = Mode.DISMANTLE
	selection_changed.emit()


func _update_ghost() -> void:
	if selected_building == null:
		highlight.set_ghost(null, Rect2())
		return
	var source := _atlas_source()
	var region := source.get_tile_texture_region(selected_building.tile_atlas_coords)
	highlight.set_ghost(source.texture, Rect2(region))


# -------------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_building_menu"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_active:
		return

	if event.is_action_pressed("secondary_action"):
		set_active(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		_handle_touch(event)
	elif _is_real_mouse(event):
		_aim_with_mouse = true
		if event.is_action_pressed("primary_action"):
			use_cell(world_to_cell(screen_to_world(event.position)))
			get_viewport().set_input_as_handled()


## A finger on the glass. A short tap uses the tile under the finger. Two
## fingers at once stop building, as the build brief asks.
func _handle_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		if touch_controls and touch_controls.is_screen_point_on_controls(touch.position):
			return
		_aim_with_mouse = false
		_touches[touch.index] = touch.position
		if _touches.size() >= 2:
			set_active(false)
		return

	if not _touches.has(touch.index):
		return
	var start: Vector2 = _touches[touch.index]
	_touches.erase(touch.index)
	if start.distance_to(touch.position) <= tap_slop:
		use_cell(world_to_cell(screen_to_world(touch.position)))


## True for events from a real mouse. On a tablet, Godot also turns every
## touch into a pretend mouse click; those are ignored here because the
## touch itself is handled in _handle_touch().
func _is_real_mouse(event: InputEvent) -> bool:
	return event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION


# ------------------------------------------------------------------- aiming

## The tile under the mouse, or the tile the player is facing.
func get_aimed_cell() -> Vector2i:
	if _aim_with_mouse:
		return world_to_cell(get_global_mouse_position())
	return get_cell_in_front_of_player()


## The tile next to the player in the direction they are facing.
## Facing diagonally gives the diagonal tile.
func get_cell_in_front_of_player() -> Vector2i:
	var step := Vector2i(roundi(player.facing.x), roundi(player.facing.y))
	return world_to_cell(player.global_position) + step


func world_to_cell(world_position: Vector2) -> Vector2i:
	return construction_layer.local_to_map(construction_layer.to_local(world_position))


## The middle of a tile, in world pixels.
func cell_to_world(cell: Vector2i) -> Vector2:
	return construction_layer.to_global(construction_layer.map_to_local(cell))


## Turns a point on the screen into a point in the world, taking the
## camera into account.
func screen_to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position


# ------------------------------------------------------------------ actions

## Builds on, or takes down from, a tile, depending on the mode.
func use_cell(cell: Vector2i) -> bool:
	if mode == Mode.DISMANTLE:
		return try_dismantle(cell)
	return try_build(selected_building, cell)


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
			return "Choose something to build first."
		Check.TOO_FAR:
			return "That is too far away."
		Check.PROTECTED:
			return "You can't build here."
		Check.BAD_GROUND:
			return "You can't build on this ground."
		Check.OCCUPIED:
			return "Something is already built here."
		Check.IN_THE_WAY:
			return "Something is in the way."
		Check.NOT_ENOUGH_MATERIAL:
			return "You need %d %s." % [building.cost_amount, building.cost_material.display_name]
		Check.NOTHING_THERE:
			return "There is nothing here to take down."
		Check.NOT_YOURS:
			return "You can only take down what you built."
		Check.BACKPACK_FULL:
			return "Your backpack is full!"
	return ""


func _atlas_source() -> TileSetAtlasSource:
	return construction_layer.tile_set.get_source(0) as TileSetAtlasSource
