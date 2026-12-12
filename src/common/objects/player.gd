extends Object
class_name Player

const ALL_CHARS := [
	Enums.State.SCIENTIST,
	Enums.State.BLEEG,
	Enums.State.EXCHANGE,
	Enums.State.MERCHANT,
	Enums.State.SHIKOBA,
	Enums.State.CLICKY,
	Enums.State.EGG,
	Enums.State.ALFHEIM,
	Enums.State.BUNKER,
	Enums.State.FLOATIE,
	Enums.State.AMY,
	Enums.State.SPIRE,
	Enums.State.BAR,
	Enums.State.PIZZA_SHOP,
	Enums.State.UFO,
	Enums.State.LILY
]

var equipped_items: Dictionary[String, Item]
var owned_items: Dictionary[String, Item]
var all_items: Dictionary[String, Item]

var all_potions: Dictionary[String, Potion]
var owned_potions: Array[String]
var equipped_potions: Array[String]

var minerals: Dictionary
var hit_strength: String
var combo_amount: int

var discovered: Dictionary[Enums.EnumType, Dictionary] = {}
var portions_changed = true
var levels: Array
var olivine_fragments: float = 0

var scientist_disabled: bool = false

signal mineral_discovered(mineral: Enums.Mineral)
signal item_upgraded(item_name: String)
signal potion_bought(potion_name: String)
signal potion_used(potion_name: String)

func _init() -> void:
	set_base_items()
	set_base_potions()
	reset_discovered()
	
	for name in Enums.Mineral.keys():
		minerals[Enums.Mineral[name]] = 0
	
	GameManager.add_mineral.connect(_add_mineral)
	
	GameManager.state_changed.connect(func (state): discover_state(state))

func reset_discovered() -> void:
	for enum_type in Enums.EnumType.keys():
		discovered[Enums.EnumType[enum_type]] = {}
	
	discovered[Enums.EnumType.STATE][Enums.State.HOME] = true

func set_base_items() -> void:
	all_items = {
		"pickaxe": Item.new({
		"name": "pickaxe",
		"description": "[gold_chance] chance to drop [gold_amount] gold per asteroid destroyed",
		"values": {
			"gold_chance": {
				"value": 0.05,
				"type": "percentage",
				"improves": true,
				"upgrade": func (x): return x + 0.05
				},
			"gold_amount": {
				"value": 5,
				"type": "basic",
				"improves": true,
				"upgrade": func (x): return x + 2
				}
			},
		"cost": 32,
		"cost_scaling": 1.7
		}),
		
		"boxing_gloves": Item.new({
			"name": "boxing_gloves",
			"description": "do [damage_multiplier] damage for the first [hits] asteroids hit",
			"cost": 26,
			"cost_scaling": 1.9,
			"values": {
				"damage_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 5.0,
					"upgrade": func (x): return x + 0.5
				},
				"hits": {
					"type": "value",
					"improves": true,
					"value": 20,
					"upgrade": func (x): return x + 5
				}
			}
		}),
		
		"combo": Item.new({
			"name": "combo",
			"description": "break asteroids for +[damage_multiplier] damage, stacks [max_combo] times",
			"cost": 29,
			"cost_scaling": 1.7,
			"values": {
				"damage_multiplier": {
					"type": "value",
					"improves": true,
					"value": 1,
					"upgrade": func (x): return x + 1
				},
				"max_combo": {
					"type": "none",
					"improves": true,
					"value": 10,
					"upgrade": func (x): return x + 3
				}
			}
		}),
		
		"stopwatch": Item.new({
			"name": "stopwatch",
			"description": "asteroids drop [mineral_multiplier] minerals in the last 5 seconds",
			"cost": 48,
			"cost_scaling": 1.7,
			"values": {
				"mineral_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 5,
					"upgrade": func (x): return x + 0.5
				}
			}
		}),
		
		#"harvesting": Item.new({
			#"name": "harvesting",
			#"description": "asteroids drop [mineral_multiplier] minerals, but don't autocollect and fling further",
			#"cost": 44,
			#"cost_scaling": 1.25,
			#"values": {
				#"mineral_multiplier": {
					#"type": "multiplier",
					#"improves": true,
					#"value": 1.5,
					#"upgrade": func (x): return x + 0.15
				#}
			#}
		#}),
		
		"mad_scientist": Item.new({
			"name": "mad_scientist",
			"description": "potions are [potion_multiplier] stronger",
			"cost": 52,
			"cost_scaling": 1.25,
			"values": {
				"potion_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 1.3,
					"upgrade": func (x): return x + 0.1
				}
			}
		}),
		
		"fortified": Item.new({
			"name": "fortified",
			"description": "asteroids are 1.5x stronger but drop [mineral_multiplier] more minerals",
			"cost": 37,
			"cost_scaling": 1.25,
			"values": {
				"mineral_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 2.,
					"upgrade": func (x): return x + 0.2
				}
			}
		}),
		
		"refined_tech": Item.new({
			"name": "refined_tech",
			"description": "multihit does [multihit_multiplier] more damage and hitbar replenishes [hitbar_multiplier] faster",
			"cost": 30,
			"cost_scaling": 1.25,
			"values": {
				"multihit_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 1.2,
					"upgrade": func (x): return x + 0.25
				},
				"hitbar_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 1.2,
					"upgrade": func (x): return x + 0.1
				}
			}
		}),
		
		"target_practice": Item.new({
			"name": "target_practice",
			"description": "rocks move more erratically but give [mineral_multiplier] minerals",
			"cost": 48,
			"cost_scaling": 1.35,
			"values": {
				"mineral_multiplier": {
					"type": "multiplier",
					"improves": true,
					"value": 1.5,
					"upgrade": func (x): return x + 0.2
				}
			}
		}),
		
		"binoculars": Item.new({
			"name": "binoculars",
			"description": "[asteroid_spawn] more asteroids",
			"cost": 39,
			"cost_scaling": 1.6,
			"values": {
				"asteroid_spawn": {
					"type": "multiplier",
					"improves": true,
					"value": 1.3,
					"upgrade": func (x): return x + 0.1
				}
			}
		})
	}
	
	#for item in all_items.keys(): owned_items[item] = all_items[item]
	#owned_items["binoculars"] = all_items["binoculars"]

func set_base_potions() -> void:
	all_potions = {
		"asteroid_storm": Potion.new({
			"name": "asteroid_storm",
			"description": "spawns [value] asteroids",
			"value": 100,
			"cost": 131
		}),
		"gatling_click": Potion.new({
			"name": "gatling_click",
			"description": "autoclicks [value] times a second for 10s",
			"value": 25,
			"cost": 162
		}),
		"gold_rush": Potion.new({
			"name": "gold_rush",
			"description": "all minerals are replaced with gold for [value]s",
			"value": 6,
			"cost": 179
		}),
		#"mega_rock": Potion.new({
			#"name": "mega_rock",
			#"description": "spawns a mega rock",
			#"cost": 50
		#}),
		#"mirror_image": Potion.new({
			#"name": "mirror_image",
			#"description": "spawn a mirror image cursor",
			#"cost": 50
		#}),
		"supernova": Potion.new({
			"name": "supernova",
			"description": "spawns a black hole",
			"cost": 68
		}),
		"supersize": Potion.new({
			"name": "supersize",
			"description": "[value]x hitbox size for 8s",
			"value": 3,
			"cost": 99
		}),
		"frenzy": Potion.new({
			"name": "frenzy",
			"description": "[value]x mineral value for 5s",
			"value": 4,
			"cost": 116
		}),
	}
	#for item in all_potions.keys(): owned_potions.append(item); owned_potions.append(item)

func _add_mineral(mineral: Enums.Mineral, amount: float) -> void:
	if not has_discovered_mineral(mineral) and amount != 0:
		discover_mineral(mineral)
		mineral_discovered.emit(mineral)
	minerals[mineral] = max(0, minerals[mineral] + amount)
	
	AchievementManager.update(AchievementManager.A.MINERAL_AMOUNT, minerals[mineral])
	AchievementManager.update(AchievementManager.A.DISCOVERED_ALL_MINERALS, discovered[Enums.EnumType.MINERAL].size())

func get_mineral(mineral: Enums.Mineral) -> int:
	return int(minerals[mineral])

func has_discovered_state(state: Enums.State) -> bool:
	return discovered[Enums.EnumType.STATE].get(state, false)

func discover_state(state: Enums.State) -> void:
	discovered[Enums.EnumType.STATE][state] = true
	
	AchievementManager.update(AchievementManager.A.CHARACTERS, 
		discovered[Enums.EnumType.STATE].keys().filter(
			func (x): 
				return x in ALL_CHARS && discovered[Enums.EnumType.STATE][x]).size())

func has_discovered_mineral(mineral: Enums.Mineral) -> bool:
	return discovered[Enums.EnumType.MINERAL].get(mineral, false)

func discover_mineral(mineral: Enums.Mineral) -> void:
	discovered[Enums.EnumType.MINERAL][mineral] = true
	mineral_discovered.emit(mineral)

func can_afford(price: float, mineral: Enums.Mineral) -> bool:
	return floor(price) <= floor(minerals[mineral])

func has_equipped(item_name: String) -> bool:
	return equipped_items.has(item_name)

func equip_item(item_name: String) -> void:
	equipped_items.set(item_name, owned_items[item_name])

func unequip_item(item_name: String) -> void:
	equipped_items.erase(item_name)

func upgrade_item(item_name: String) -> void:
	if owned_items.has(item_name):
		owned_items[item_name].upgrade()
	else:
		owned_items[item_name] = all_items[item_name]
		owned_items[item_name].update_cost()
	
	item_upgraded.emit(item_name)

func buy_potion(potion_name: String) -> void:
	owned_potions.append(potion_name)
	potion_bought.emit(potion_name)

func use_potion(potion_name: String) -> void:
	GameManager.player.equipped_potions.erase(potion_name)
	GameManager.player.owned_potions.erase(potion_name)
	potion_used.emit(potion_name)
