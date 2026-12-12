extends Resource
class_name SaveData

@export var version := 1.1

"""
SAVE DETAILS:

day
game version
stats
items
potions
mineral amounts
current planet
settings
skill nodes
discovered minerals
discovered states
dialogue progress
wheel state
current drink modifiers
rng seed
owned drones
drone grid
tutorial progress
days taken
merchant day

states:
	discovered, revealed, dialogue progress
"""

@export var demo_mode: bool = true

@export var day: int

@export var tutorial_progress: Array[Enums.Tutorial]

@export var next_merchant_day: int = -1

@export var endless_mode: bool

@export var rng_seed: int

@export var planet: Enums.Planet

# "stat_name": level
@export var stat_levels: Dictionary[String, int]

# State: [discovered, revealed, dialogue_progress]
@export var states: Dictionary[Enums.State, StateData]

@export var mineral_amounts: Dictionary[int, float]
@export var discovered_minerals: Array[Enums.Mineral]

@export var owned_items: Dictionary[String, int]

@export var owned_potions: Array[String]

@export var wheel_upgrades: Array[int]

@export var nodes: Dictionary

@export var active_drinks: Array[ActiveDrink]
@export var owned_bar_items: Dictionary[String, int]

# Array[DroneEnums.DroneType]
@export var drone_types: Array

# Array[int]
@export var drone_levels: Array

@export var merging_drone_types: Array
@export var merging_drone_levels: Array
@export var merging_days_left: int

@export var drone_shape: Array[Array]

# Array -> [[row, column], [row, column], ...]
@export var unlocked_cans: Dictionary[HotspotManager.HotspotType, Array]

@export var eruption_progress: float = .01

@export var scavenged_today: bool = false

@export var expedited_today: bool = false

# list of all node instance IDs
@export var spire_nodes: Array[int]

@export var active_pizzas: Array[Pizza]

@export var adjacency_bonuses: Dictionary[DroneEnums.DroneType, AdjacencyBonus]

@export var days_taken: Array[int]

@export var spins: int
#var states: Array
#var stats: Dictionary
#
#func _init() -> void:
	#StatManager.stat_upgraded.connect(update_stat)
#
#func update_stat(stat_name: String) -> void:
	#stats.set(stat_name, StatManager.get_stat(stat_name).level)
#
#func save_stats() -> void:
	#stats.clear()
	#for stat in StatManager.stats.keys(): # Dictionary[String, Stat]
		#stats.set(stat, StatManager.stats[stat].level)
