extends Control

const DRAGGING_OFFSET = Vector2(2, 2)
const DRAGGING_DRONE = preload("uid://76qblayn7iji")

@onready var launch: TextureButton = $"../Launch"
@onready var close_tab: TextureButton = $"../../CloseTab"

@onready var positions: DronePositions = $HBoxContainer/MarginContainer/MarginContainer2/DronePositions/Positions
@onready var drone_grid: DroneGrid = $HBoxContainer/MarginContainer/MarginContainer2/DronePositions/DroneGrid

var active_dragging: Array[DraggingDrone]
var currently_dragging: DraggingDrone
var hovering: DroneTile

var equipped: Dictionary[DroneTile, DraggingDrone] = {}

func _ready() -> void:
	GameManager.state_changed.connect(
		func (s):
			if s == Enums.State.MISSION:
				equip_drones()
	)
	
	drone_grid.drag_started.connect(start_drag)
	positions.entered_tile.connect(hover)
	positions.exited_tile.connect(off_hover)
	
	positions.resized.connect(realign_drones.call_deferred.call_deferred.call_deferred.call_deferred)
	
	DroneManager.drone_removed.connect(unequip_drone)

func realign_drones() -> void:
	for tile in equipped.keys():
		equipped[tile].global_position = tile.global_position + DRAGGING_OFFSET

func unequip_drone() -> void:
	for tile in equipped.keys():
		if !(equipped.get(tile).drone_stats in DroneManager.owned_drones):
			var dragging_drone = equipped.get(tile)
			
			drone_grid.merging_drones[dragging_drone.drone_stats.drone_type]\
				[dragging_drone.drone_stats.level] -= 1
			
			equipped.erase(tile)
			active_dragging.erase(dragging_drone)
			dragging_drone.queue_free()

func equip_drones() -> void:
	for tile in equipped.keys():
		if equipped.get(tile) == null:
			continue
		var new_position = DronePosition.new()
		# because drone pos is from centre and coords are from top right
		new_position.x = tile.coords.x - 2
		new_position.y = tile.coords.y - 2
		new_position.drone_stats = equipped.get(tile).drone_stats
		new_position.effect = tile.drone_effect
		DroneManager.equipped_drones.append(new_position)

func hover(tile: DroneTile) -> void:
	if !tile.unlocked: return
	positions.select_tile(tile)
	hovering = tile

func off_hover(tile: DroneTile) -> void:
	if !tile.unlocked: return
	tile.deselect()
	hovering = null

func start_drag(drone: DisplayedDrone) -> void:
	var new_dragging = DRAGGING_DRONE.instantiate() as DraggingDrone
	new_dragging.drone_stats = drone.drone_stats
	add_child(new_dragging)
	
	new_dragging.global_position = drone.global_position
	new_dragging.start_drag()
	new_dragging.drone.button_down.connect(func ():
		currently_dragging = new_dragging
		equipped.erase(equipped.find_key(new_dragging))
		new_dragging.start_drag()
	)
	
	# replace this drone
	new_dragging.drone.mouse_entered.connect(
		func ():
			if currently_dragging == null || currently_dragging == new_dragging:
				return
			hovering = equipped.find_key(new_dragging)
	)
	
	new_dragging.drone.mouse_exited.connect(func (): hovering = null)
	
	currently_dragging = new_dragging
	active_dragging.append(currently_dragging)

func end_drag() -> void:
	if currently_dragging == null: 
		return
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUTTON_UP)
	if hovering == null:
		currently_dragging.end_drag()
		drone_grid.end_drag(currently_dragging.drone_stats)
		active_dragging.erase(currently_dragging)
		currently_dragging.queue_free()
		return
	
	if equipped.get(hovering) != currently_dragging && equipped.get(hovering) != null:
		var replacing = equipped.get(hovering)
		drone_grid.end_drag(replacing.drone_stats)
		active_dragging.erase(replacing)
		replacing.queue_free()
	
	currently_dragging.end_drag()
	currently_dragging.global_position = hovering.global_position + DRAGGING_OFFSET
	equipped.set(hovering, currently_dragging)
	currently_dragging = null

func _input(event: InputEvent) -> void:
	#drone_grid.arrange_drones()
	if event is InputEventMouseButton && event.is_released() && \
	event.button_index == MOUSE_BUTTON_LEFT && currently_dragging != null:
		end_drag()
