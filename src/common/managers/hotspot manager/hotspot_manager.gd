extends Node

enum HotspotType {
	RAMPAGE,
	PRECISION,
	CHAOS
}

enum StatType {
	FIRE_RATE,
	DAMAGE,
	AMMO_REGEN,
	SPREAD,
	HOMING,
	PIERCE,
	DOUBLE_SHOT,
	EXPLOSION,
	BULLET_SIZE,
	BOUNCES,
	FREEZE_CHANCE,
	LIGHTNING_CHANCE,
	
	SIZE,
	COOLDOWN,
	DURATION
}

"""
DRONE AREAS:

each one has size
spawn frequency?


Rampage:
	fire rate increase
	damage increase
	passive ammo regen
	decrease accuracy
	double shot chance

Precision:
	homing
	pierce
	accuracy
	damage increase
	fire rate decrease

Chaos:
	explosion
	bullet size
	bounces
	freeze effects
	lightning
"""

const HOTSPOT_COLOURS: Dictionary[HotspotType, Dictionary] = {
	HotspotType.RAMPAGE: {
		"dark": Color(0.682, 0.137, 0.204, 1.0),
		"light": Color(0.984, 0.42, 0.114, 1.0)
	},
	HotspotType.PRECISION: {
		"dark": Color(0.043, 0.369, 0.396, 1.0),
		"light": Color(0.055, 0.686, 0.608, 1.0)
	},
	HotspotType.CHAOS: {
		"dark": Color(0.459, 0.235, 0.329, 1.0),
		"light": Color(0.812, 0.396, 0.498, 1.0)
	}
}

const DEFAULT_STATS: Dictionary[HotspotType, Dictionary] = {
	HotspotType.RAMPAGE: {
		StatType.COOLDOWN: 16.,
		StatType.SIZE: 20.,
		StatType.DURATION: 3.,
		
		StatType.FIRE_RATE: 2.,
		StatType.DAMAGE: 2.,
		StatType.AMMO_REGEN: 20.,
		StatType.SPREAD: 2.,
		StatType.DOUBLE_SHOT: 0.15
	},
	HotspotType.PRECISION: {
		StatType.COOLDOWN: 16.,
		StatType.SIZE: 20.,
		StatType.DURATION: 3.,
		
		StatType.AMMO_REGEN: 5,
		StatType.HOMING: 0.05,
		StatType.PIERCE: 1,
		StatType.SPREAD: 0.8,
		StatType.DAMAGE: 4.,
		StatType.FIRE_RATE: 0.7
	},
	HotspotType.CHAOS: {
		StatType.COOLDOWN: 16.,
		StatType.SIZE: 20.,
		StatType.DURATION: 3.,
		
		StatType.AMMO_REGEN: 5,
		StatType.EXPLOSION: 0.3,
		StatType.BULLET_SIZE: 2.,
		StatType.BOUNCES: 1.,
		StatType.FREEZE_CHANCE: 0.2,
		StatType.LIGHTNING_CHANCE: 0.2
	}
}

var unlocked_hotspots: Array[HotspotType] = []

var current_stats: Dictionary[HotspotType, Dictionary]

signal unlocked_hotspot(h: HotspotType)
signal bought_can(h: HotspotType, row: int, column: int)

func _ready() -> void:
	setup_stats()

func setup_stats() -> void:
	current_stats = DEFAULT_STATS.duplicate_deep()
	unlocked_hotspots = [] 

func get_stat_description(stat_type: StatType, amount: float, row: int) -> String:
	amount = get_scaled_stat(stat_type, amount, row)
	var percentage = int(ceil((amount) * 100))
	var v = str(snappedf(amount, 0.1)).trim_suffix(".0")
	match stat_type:
		StatType.COOLDOWN: return "-" + str(snappedf(-amount, 0.1)).trim_suffix(".0") + "s cooldown"
		StatType.DURATION: return "+" + v + "s duration"
		StatType.FIRE_RATE: return "+" + str(percentage) + "% fire rate"
		StatType.DAMAGE: return "+" + str(percentage) + "% damage"
		StatType.AMMO_REGEN: return "drones regenerate +" + v + " ammo per second"
		StatType.SPREAD: return "shots are +" + str(-percentage) + "% more accurate"
		StatType.DOUBLE_SHOT: return "+" + str(percentage) + "% double shot chance"
		StatType.HOMING: return "all shots have +" + str(percentage) + "% homing strength"
		StatType.PIERCE: return "+" + v + " pierce"
		StatType.EXPLOSION: return "+" + str(percentage) + "% explosion chance"
		StatType.BULLET_SIZE: return "+" + str(percentage) + "% bullet size"
		StatType.BOUNCES: return "+" + v + " bullet bounces"
		StatType.FREEZE_CHANCE: return "+" + str(percentage) + "% freeze chance"
		StatType.LIGHTNING_CHANCE: return "+" + str(percentage) + "% lightning chance"
	
	return ""

func upgrade_stat(type: HotspotType, can: TextureButton) -> void:
	if !can.has_meta("upgrade"): return
	var upgrade = can.get_meta("upgrade") as HotspotUpgrade
	current_stats[type][upgrade.stat] += get_scaled_stat(upgrade.stat, upgrade.amount, can.get_meta("row"))
	bought_can.emit(type, can.get_meta("row"), can.get_meta("column"))

func get_scaled_stat(stat: StatType, amount: float, row: int) -> float:
	match stat:
		StatType.DURATION, StatType.COOLDOWN: return amount + floor(row / 2.) * sign(amount)
		StatType.FIRE_RATE, StatType.DAMAGE, StatType.BULLET_SIZE: return amount * 1. + (row * .3)
		StatType.HOMING, StatType.DOUBLE_SHOT, \
		StatType.EXPLOSION, StatType.FREEZE_CHANCE, StatType.LIGHTNING_CHANCE: return amount + (row * .1)
		StatType.PIERCE, StatType.BOUNCES: return amount + int(ceil(row * 1.4))
		StatType.AMMO_REGEN: return amount + (row * 2)
		StatType.SPREAD: return amount - (row * 0.15)
	
	return amount

func is_unlocked(hotspot_type: HotspotType) -> bool:
	return unlocked_hotspots.has(hotspot_type)

func get_colours(hotspot_type: HotspotType) -> Dictionary:
	return HOTSPOT_COLOURS.get(hotspot_type)

func get_stat(hotspot_type: HotspotType, stat_type: StatType) -> float:
	return current_stats[hotspot_type][stat_type]

func unlock_hotspot(h: HotspotType) -> void:
	unlocked_hotspots.append(h)
	unlocked_hotspot.emit(h)
