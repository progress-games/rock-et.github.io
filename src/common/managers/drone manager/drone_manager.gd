extends Node2D

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY
}

enum Reward {
	NOTHING,
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY
}

const RARITY_COLOURS = {
	Rarity.COMMON: Color(0.78, 0.863, 0.816, 1.0),
	Rarity.UNCOMMON: Color(0.118, 0.737, 0.451, 1.0),
	Rarity.RARE: Color(0.302, 0.396, 0.706, 1.0),
	Rarity.EPIC: Color(0.565, 0.369, 0.663, 1.0),
	Rarity.LEGENDARY: Color(0.969, 0.588, 0.09, 1.0)
}

@export var default_stats: Dictionary[DroneEnums.DroneType, DroneStats]

@export_group("floatie")
@export var drone_rarities: Dictionary[Rarity, DroneRarity]
@export var drone_colours: Dictionary[DroneEnums.DroneType, ColorPair]

@export_group("positions")
@export var drone_effects: Dictionary[DroneEnums.DroneEffect, DroneEffect]

var owned_drones: Array[DroneStats]
var equipped_drones: Array[DronePosition]
var upgrade_funcs: Dictionary[DroneEnums.DroneType, Array]
var expedited_today: bool = false
var drone_shape: DroneShape

var adjacency_bonuses: Dictionary[DroneEnums.DroneType, AdjacencyBonus]

var discovered_drones: Array[DroneEnums.DroneType]

signal drone_added
signal drone_removed
@warning_ignore("unused_signal")
signal scavenged
signal expedited
signal drone_discovered()
signal added_adjacency_bonus

"""
DronePosition -> DroneTile
DroneTile should hold DroneStats
"""
func _ready() -> void:
	drone_shape = DroneShape.new()
	
	expedited.connect(expedite)
	GameManager.day_changed.connect(func (_d): expedited_today = false)
	
	init_upgrade_funcs()
	#add_new_drone(DroneEnums.DroneType.FLAILER)
	#add_new_drone(DroneEnums.DroneType.LASER)
	#add_new_drone(DroneEnums.DroneType.SNIPER)
	#add_new_drone(DroneEnums.DroneType.PRICKER)
	#add_new_drone(DroneEnums.DroneType.LAUNCHER)
	#add_new_drone(DroneEnums.DroneType.FLAMETHROWER)
	#add_new_drone(DroneEnums.DroneType.SPRAYER)
	#add_new_drone(DroneEnums.DroneType.SHOTGUNNER)
	#add_new_drone(DroneEnums.DroneType.GUNNER)
	#add_new_drone(DroneEnums.DroneType.GUNNER)
	#add_new_drone(DroneEnums.DroneType.GUNNER)
	add_new_drone(DroneEnums.DroneType.GUNNER)
	
	
	GameManager.state_changed.connect(
		func (s: Enums.State):
			if s == Enums.State.MISSION && GameManager.get_pizza_stat("pepperoni") > 0.:
				random_drone()
			if s == Enums.State.MISSION && !GameManager.player.has_discovered_state(Enums.State.FLOATIE):
				mission_started()
			if s != Enums.State.MISSION and equipped_drones.size() > 0:
				mission_ended()
	)

func add_adjacency_bonus(d: DroneEnums.DroneType, b: AdjacencyBonus) -> void:
	adjacency_bonuses.set(d, b)
	added_adjacency_bonus.emit()

func expedite() -> void:
	expedited_today = true

func get_quantity(drone_stats: DroneStats) -> int:
	var drone_type = drone_stats.drone_type
	var level = drone_stats.level
	return owned_drones.reduce(
		func (a, x):
			return a + (1 if x.drone_type == drone_type && x.level == level else 0),
			0
	)

func init_upgrade_funcs() -> void:
	upgrade_funcs = {
		# COMMON
		DroneEnums.DroneType.GUNNER: [
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + 1.],
			[DroneEnums.StatType.DAMAGE, func (v): return (v + 3.)],
			[DroneEnums.StatType.AMMO, func (v): return v + 4]
		],
		DroneEnums.DroneType.SHOTGUNNER: [
			[DroneEnums.StatType.PIERCE, func (v): return v + 1],
			[DroneEnums.StatType.AMMO, func (v): return v + 12],
			[DroneEnums.StatType.DAMAGE, func (v): return (v + 2.)],
		],
		#UNCOMMON
		DroneEnums.DroneType.SPRAYER: [
			[DroneEnums.StatType.DAMAGE, func (v): return v + 1.],
			[DroneEnums.StatType.AMMO, func (v): return v + 25],
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + 1.5],
		],
		DroneEnums.DroneType.SNIPER: [
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + .4],
			[DroneEnums.StatType.AMMO, func (v): return v + 4],
			[DroneEnums.StatType.DAMAGE, func (v): return v + 4],
		],
		# RARE
		DroneEnums.DroneType.LAUNCHER: [
			[DroneEnums.StatType.EXPLOSION_SIZE, func (v): return v + 0.5],
			[DroneEnums.StatType.AMMO, func (v): return v + 6],
			[DroneEnums.StatType.DAMAGE, func (v): return v + 5.],
			[DroneEnums.StatType.EXPLOSION_DAMAGE, func (v): return v + 6.]
		],
		DroneEnums.DroneType.HEATSEEKER: [
			[DroneEnums.StatType.HOMING_STRENGTH, func (v): return v + 0.05],
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + 1.],
			[DroneEnums.StatType.DAMAGE, func (v): return v + 7],
			[DroneEnums.StatType.AMMO, func (v): return v + 4]
		],
		# EPIC
		DroneEnums.DroneType.PRICKER: [
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + 0.5],
			[DroneEnums.StatType.AMMO, func (v): return v + 8],
			[DroneEnums.StatType.PIERCE, func (v): return v + 1],
		],
		DroneEnums.DroneType.FLAILER: [
			[DroneEnums.StatType.PIERCE, func (v): return v + 2],
			[DroneEnums.StatType.DAMAGE, func (v): return v + 2.],
			[DroneEnums.StatType.BULLET_SPEED, func (v): return v + 2]
		],
		# LEGENDARY
		DroneEnums.DroneType.LASER: [
			[DroneEnums.StatType.LASER_DPS, func (v): return v + 15],
			[DroneEnums.StatType.AMMO, func (v): return v + 30],
		],
		DroneEnums.DroneType.FLAMETHROWER: [
			[DroneEnums.StatType.AMMO, func (v): return v + 40],
			[DroneEnums.StatType.FIRE_RATE, func (v): return v + 10],
			[DroneEnums.StatType.BURN_DAMAGE, func (v): return v + 5]
		]
	}

func add_new_drone(drone_type: DroneEnums.DroneType) -> void:
	owned_drones.append(get_new_drone(drone_type))
	drone_added.emit()
	
	if !discovered_drones.has(drone_type):
		discovered_drones.append(drone_type)
		drone_discovered.emit()

func add_drone(drone: DroneStats) -> void:
	owned_drones.append(drone)
	drone_added.emit()
	
	if !discovered_drones.has(drone.drone_type):
		discovered_drones.append(drone.drone_type)
		drone_discovered.emit()

func mission_started() -> void:
	var drone_pos = DronePosition.new()
	drone_pos.drone_stats = owned_drones[0]
	equipped_drones.append(drone_pos)

func random_drone() -> void:
	var drone_pos = DronePosition.new()
	drone_pos.drone_stats = get_new_drone(DroneEnums.DroneType.values().pick_random())
	equipped_drones.append(drone_pos)

func mission_ended() -> void:
	equipped_drones.clear()

# Array[DroneStats]
func get_unique_drones() -> Array:
	return owned_drones.reduce(
		func (a, x: DroneStats):
			return a if a.any(func (_x): return x.level == _x.level && x.drone_type == _x.drone_type) \
				else a + [x], [])

func get_drone_upgrade_stat(drone: DroneStats) -> DroneEnums.StatType:
	return upgrade_funcs[drone.drone_type]\
		[(drone.level - 1) % upgrade_funcs[drone.drone_type].size()][0]

func upgrade_drone(drone: DroneStats) -> void:
	var upgrading_idx = (drone.level - 1) % upgrade_funcs[drone.drone_type].size()
	var upgrading_stat = get_drone_upgrade_stat(drone)
	var current_value: float = drone.stats.get(upgrading_stat, 0.)
	
	drone.stats.set(
		upgrading_stat, 
		upgrade_funcs[drone.drone_type][upgrading_idx][1].call(current_value)
	)
	drone.level += 1

func get_new_drone(drone_type: DroneEnums.DroneType) -> DroneStats:
	return default_stats.get(drone_type).duplicate_deep()

func remove_drone(drone: DroneStats) -> void:
	#print_debug(owned_drones)
	var idx = owned_drones.find(drone)
	#print_debug(owned_drones, ", ", drone)
	if idx == -1:
		print_debug('what')
	owned_drones.pop_at(idx)
	drone_removed.emit()

func get_drone_sprite(drone_type: DroneEnums.DroneType) -> CompressedTexture2D:
	return load("res://mission/drones/assets/body/" + \
		DroneEnums.DroneType.find_key(drone_type).to_lower() + ".png")

func get_bullet_sprite(drone_type: DroneEnums.DroneType) -> CompressedTexture2D:
	return load("res://mission/drones/assets/bullet/" + \
		DroneEnums.DroneType.find_key(drone_type).to_lower() + ".png")

func get_reward(reward: Reward) -> DroneEnums.DroneType:
	var rarity = reward - 1
	return drone_rarities[rarity].drones.pick_random()

func get_upgrade_duration(_drone: DroneStats, _levels: int) -> int:
	return 1#max(round(sqrt(5 * levels) - 1) - 1, 1)

func get_drone_rarity(drone_type: DroneEnums.DroneType) -> Rarity:
	for rarity in drone_rarities.keys():
		if drone_type in drone_rarities[rarity].drones:
			return rarity
	
	return Rarity.COMMON

func get_rarity_colour(drone_type: DroneEnums.DroneType) -> Color:
	var drone_rarity: Rarity
	for rarity in drone_rarities.keys():
		if drone_type in drone_rarities[rarity].drones:
			drone_rarity = rarity
			break
	
	return RARITY_COLOURS[drone_rarity]
