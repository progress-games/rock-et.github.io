extends Node

"""
manage the current save file.
create a new save file for a new game
trigger the save file when necessary
write the save file to disk when necessary
load a save file with a specified name for debugging purposes
"""

const AUTOSAVE_FREQUENCY := 60 # every minute
const CURRENT_VERSION := "1.1"

var loading_save: bool = true
var demo_mode: bool = true

signal get_unlocked_nodes(dict: Dictionary)
signal set_unlocked_nodes(dict: Dictionary)

signal read_dialogue(state: Enums.State)
signal request_next_merchant_day()

signal loaded_save()

var save: SaveData

func _ready() -> void:
	for file_name in DirAccess.get_files_at("user://"):
		if file_name.ends_with(".save"):
			DirAccess.remove_absolute("user://" + file_name)
	
	GameManager.day_changed.connect(redirect(day_changed))
	GameManager.planet_changed.connect(redirect(planet_changed))
	GameManager.add_mineral.connect(redirect(update_mineral_amount))
	GameManager.state_changed.connect(redirect(update_discovered_states))
	GameManager.state_revealed.connect(redirect(state_revealed))
	GameManager.tutorial_read.connect(redirect(tutorial_read))
	GameManager.endless_started.connect(redirect(endless_started))
	GameManager.bought_pizza.connect(redirect(bought_pizza))
	
	DroneManager.drone_shape.unlocked_tile.connect(redirect(tile_unlocked))
	DroneManager.drone_added.connect(redirect(drone_added))
	DroneManager.scavenged.connect(redirect(scavenged))
	DroneManager.expedited.connect(redirect(expedited))
	DroneManager.added_adjacency_bonus.connect(redirect(added_adjacency_bonus))
	
	GameManager.player.mineral_discovered.connect(redirect(update_discovered_minerals))
	GameManager.player.item_upgraded.connect(redirect(item_upgraded))
	GameManager.player.potion_bought.connect(redirect(potion_bought))
	GameManager.player.potion_used.connect(redirect(potion_used))
	
	read_dialogue.connect(redirect(update_dialogue_progress))
	
	StatManager.stat_upgraded.connect(redirect(stat_upgraded))
	StatManager.wheel_upgraded.connect(redirect(wheel_upgraded))
	
	HotspotManager.unlocked_hotspot.connect(redirect(unlocked_hotspot))
	HotspotManager.bought_can.connect(redirect(bought_can))
	
	BounceEffectManager.node_unlocked.connect(redirect(spire_node_unlocked))
	
	DrinksManager.drinks_updated.connect(redirect(drinks_updated))
	DrinksManager.item_bought.connect(redirect(drink_item_bought))
	
	var autosave_timer = Timer.new()
	autosave_timer.timeout.connect(store_save)
	add_child(autosave_timer)
	autosave_timer.start(AUTOSAVE_FREQUENCY)

func added_adjacency_bonus() -> void:
	save.adjacency_bonuses = DroneManager.adjacency_bonuses

func bought_pizza(p: Pizza) -> void:
	save.active_pizzas.append(p)

func drink_item_bought(n: String) -> void:
	save.owned_bar_items.set(n, save.owned_bar_items.get(n, 0) + 1)

func drinks_updated() -> void:
	save.active_drinks = DrinksManager.active_drinks

func expedited() -> void:
	save.expedited_today = true

func spire_node_unlocked(id: int) -> void:
	save.spire_nodes.append(id)

func scavenged() -> void:
	save.scavenged_today = true

func unlocked_hotspot(h: HotspotManager.HotspotType) -> void:
	save.unlocked_cans.set(h, [])

func bought_can(h: HotspotManager.HotspotType, row: int, column: int) -> void:
	save.unlocked_cans[h].append([row, column])

func merge_started(drones: Array, duration: int) -> void:
	save.merging_drone_types = drones.map(func (d: DroneStats): return d.drone_type)
	save.merging_drone_levels = drones.map(func (d: DroneStats): return d.level)
	save.merging_days_left = duration

func drone_added() -> void:
	save.drone_types = DroneManager.owned_drones.map(func (x): return x.drone_type)
	save.drone_levels = DroneManager.owned_drones.map(func (x): return x.level)

func tile_unlocked(_x, _y) -> void:
	pass

func wheel_upgraded(idx: int) -> void:
	save.wheel_upgrades.append(idx)

func endless_started() -> void:
	save.endless_mode = true

func tutorial_read(t: Enums.Tutorial) -> void:
	save.tutorial_progress.append(t)

func is_loading() -> bool:
	return loading_save

func redirect(f: Callable) -> Callable:
	return func (a=null,b=null, c=null): 
		if !SaveManager.is_loading(): 
			match f.get_argument_count():
				0: f.call()
				1: f.call(a)
				2: f.call(a, b)
				3: f.call(a, b, c)

func day_changed(day: int) -> void:
	save.day = day
	save.merging_days_left -= 1
	save.scavenged_today = false
	save.expedited_today = false
	save.active_pizzas.clear()
	get_unlocked_nodes.emit(save.nodes)

func planet_changed(planet: Enums.Planet) -> void:
	save.planet = planet

func update_discovered_states(state: Enums.State) -> void:
	save.states[state].discovered = true

func state_revealed(state: Enums.State) -> void:
	save.states[state].revealed = true

func stat_upgraded(stat: Stat) -> void:
	save.stat_levels[stat.stat_name] += 1

func update_mineral_amount(mineral: Enums.Mineral, _a) -> void:
	save.mineral_amounts.set(mineral, GameManager.player.get_mineral(mineral))

func update_discovered_minerals(mineral: Enums.Mineral) -> void:
	save.discovered_minerals.append(mineral)

func update_dialogue_progress(state: Enums.State) -> void:
	save.states[state].dialogue_progress += 1

func item_upgraded(item_name: String) -> void:
	if !save.owned_items.has(item_name):
		save.owned_items.set(item_name, 1)
	save.owned_items[item_name] = GameManager.player.all_items[item_name].level

func potion_bought(potion_name: String) -> void:
	save.owned_potions.append(potion_name)

func potion_used(potion_name: String) -> void:
	save.owned_potions.erase(potion_name)

func update_spins(s: int) -> void:
	if loading_save: return
	save.spins = s

func new_save(save_name: String = "save") -> void:
	save = SaveData.new()
	
	save.rng_seed = randi_range(0, 9999999)
	seed(save.rng_seed)
	
	save.day = GameManager.day
	save.demo_mode = demo_mode
	
	save.states = {}
	for state in Enums.State.values():
		save.states.set(state, StateData.new())
	
	save.mineral_amounts = {}
	for mineral in Enums.Mineral.values():
		save.mineral_amounts.set(mineral, 0.)
	
	save.stat_levels = {}
	for stat_name in StatManager.stats.keys():
		save.stat_levels.set(stat_name, StatManager.stats[stat_name].level)
	
	store_save(save_name)
	
	loaded_save.emit()
	loading_save = false

func store_save(save_name: String = "save") -> void:
	if save == null: return
	drone_added()
	request_next_merchant_day.emit()
	get_unlocked_nodes.emit(save.nodes)
	save.planet = GameManager.planet
	save.drone_shape = DroneManager.drone_shape.current_shape
	save.eruption_progress = GameManager.eruption_progress
	save.days_taken = GameManager.days_taken
	ResourceSaver.save(save, "user://" + save_name + ".tres")

func load_save(save_name: String = "save") -> void:
	save = load("user://" + save_name + ".tres")
	loading_save = true
	
	seed(save.rng_seed)
	
	if save.endless_mode: GameManager.start_endless()
	
	GameManager.day_changed.emit(save.day)
	GameManager.planet_changed.emit(save.planet)
	save.tutorial_progress.map(GameManager.read_tutorial)
	GameManager.eruption_progress = save.eruption_progress
	
	for i in range(save.days_taken.size()):
		GameManager.days_taken[i] = save.days_taken[i]
	
	if save.eruption_progress == 0.:
		GameManager.erupted.emit()
	
	StatManager._set_base_stats()
	for stat_name in save.stat_levels.keys():
		var level = save.stat_levels[stat_name]
		var base_level = StatManager.get_stat(stat_name).level
		for i in range(level - base_level):
			StatManager.upgrade_stat(stat_name) 
	
	GameManager.player.owned_items.clear()
	GameManager.player.set_base_items()
	for item_name in save.owned_items.keys():
		for i in range(save.owned_items[item_name]):
			GameManager.player.upgrade_item(item_name)
	
	GameManager.player.owned_potions = save.owned_potions
	
	for mineral in save.mineral_amounts:
		GameManager.player.minerals[mineral] = save.mineral_amounts[mineral]
	
	GameManager.player.reset_discovered()
	for mineral in save.discovered_minerals:
		GameManager.player.discover_mineral(mineral)
	
	for state in save.states.keys():
		if save.states[state].discovered:
			GameManager.player.discover_state(state)
	
	#DroneManager.drone_shape.load_shape(save.drone_shape)
	
	set_unlocked_nodes.emit(save.nodes)
	# revealed states are managed in home
	# dialogue progress is managed in dialogue managers
	
	DroneManager.owned_drones.clear()
	for i in range(save.drone_types.size()):
		var drone_type = save.drone_types[i]
		var drone = DroneManager.get_new_drone(drone_type)
		for l in range(save.drone_levels[i] - 1):
			DroneManager.upgrade_drone(drone)
		
		DroneManager.add_drone(drone)
	
	DroneManager.drone_shape.load_shape(save.drone_shape)
	DroneManager.adjacency_bonuses = save.adjacency_bonuses
	
	DrinksManager.active_drinks = save.active_drinks
	
	GameManager.active_pizzas = save.active_pizzas
	
	loaded_save.emit()
	loading_save = false

func save_exists(save_name: String = "save") -> bool:
	if FileAccess.file_exists("user://" + save_name + ".tres"):
		var s = get_save()
		return s.day > 1
	
	return false

func load_if_exists(save_name: String = "save") -> void:
	if save_exists(save_name): 
		load_save(save_name)
	else:
		new_save(save_name)

func get_save(save_name: String = "save") -> SaveData:
	return load("user://" + save_name + ".tres")

func get_state_data(state: Enums.State) -> StateData:
	return save.states.get(state)
