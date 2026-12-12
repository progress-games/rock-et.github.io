extends Node

enum A {
	MINERAL_AMOUNT, # Joined the 1% - have 100,000 of any one mineral
	MINERAL_MULTIPLIER, # Found an exploit - have a 10x mineral multiplier
	CURSOR_SIZE, # Multi-multi hit - have a cursor size of 150px
	SPEEDRUN, # Speedrunner - beat the game in under 100 days
	WIN, # Escape? - find some lasagna, a translator, and a cupcake
	WIN_NG, # Escaped - beat NG+
	CHARACTERS, # Extroverted - meet every character
	BROKE_MULTI_IN_1, # Hit optimally - dsestroy 20 asteroids in one hit
	DISCOVERED_ALL_MINERALS, # Collector - discover every mineral
	DAMAGE, # Ouch - deal x damage
	BREAK_ASTEROIDS, # Bad day to be an asteroid - break x asteroids
	START, # crash - crash-landed on dyrt
	
	RED_PORTION, # My intentions are beyond your understanding - upgrade the red portion size
	STRONG_TRADE, # Retired early - make 30K from 1 trade
	BIRD_KILLED, #Hunter - kill a bird
	POTIONS, # Multitasker - use 3 potions at once
	ITEMS, # Synergy Savant - equip 4 items at once
	TERRIBLE_TRADE, #Kids, we're moving - make a terrible trade
	TREES, # Deforestation - knock down every tree
	MINERAL_VALUE, # Profitmaxxing - max out mineral value
	RIVER, # Yum! - eat something from the river
	DIRT_SPEEDRUN, # Dirt muncher - beat dyrt in less than 30 days
	PIZZA, # mangia! - eat a slice of pizza
	MERCHANT, # max out the merchant
	
	BAR_BUYOUT, # You might have a problem - buy out the bar
	ENHANCED_DRINK, #Pinging - buy an enhanced drink
	POWERUP_MULTI, # Powered up - hit 3 powerups at once
	SUPER_POWERUP, # Golden power - hit a super powerup
	SKILL_TREE, # Incremental gamer - max out a skill tree
	ULTRA_RARE_LOSS, # THE WHEEL IS TOO FAST - land on an ultra rare loss
	ULTRA_RARE_WIN, # Mastered the art of gambling - land on an ultra rare win
	KRUOS, # What's all this then? - discover a new planet
	ALFHEIM_LIGHTS, # all of the lights - turn every alfheim light on
	BREAK_ICE, # icebreaker - break the ice
	KRUOS_SPEEDRUN, # snow angles - beat kruos in less than X days
	UNLOCK_GEELB, # geelb backwards - translate geelb's nonense
	
	VULCAN, # anyone else hot? - discover another new planet
	DRONE, # clicking not required - equip a drone
	LEGENDARY_DRONE, # feeling OP - equip a legendary drone
	SATOSHI_MAX, # feel inner calm - max out a Satoshi path
	FULLY_REPAIR, # ready for re-entry - fully repair your ship
	ERUPTION, # did someone fart? - survive an eruption
	HOTSPOTS, # overclocked - use 3 hotspots at once
	EXPEDITE, # time is money - expedite a merge
	DRONE_LEVEL, # it's alive! - create a level 50 drone
	VULCAN_SPEEDRUN, # singed - beat vulcan in less than X days
	LILY, # the jigsaw begins - unlock an adjacency bonus
	EVERY_ADJACENCY_BONUS, # puzzle genre unlocked - unlock every adjacency bonus
	
	ITEM_LEVEL, # fine tuned - create a level 50 item
	COMBO_SIZE, # locked in - reach a combo multiplier of 50x
	ASTEROID_SPAWN_RATE, # meteor shower - create a 5x asteroid spawn rate modifier
	STRONG_TRADER, # day trader - get 10 strong trades in a row
	ULTRA_RARE_ROW, # professional gambler - land on 3 ultra rares in a row
	MICRODOSES, # macrodosing - have 10 microdoses active at once
	DRONES_AT_ONCE, # space for everyone! - equip 10 drones at once
	HOTSPOT_CANS, # doomsday bunker mukbang - eat every can for a hotspot
	EXPLOSIONS, # bomb squad technician - create 1,000 explosions
	LIGHTNING, # thunderstorm - chain lightning 10,000 times
	#INSANITY, # mastery - beat vulcan without upgrading your ship health
	ERRATIC_ASTEROIDS, # reach a 10x erratic asteroid multiplier
	FLOATIE_ARMS, # Do you need a hand? - find floaties arms 
}

"""
Simple achievements:
	AchievementManager.unlock(AchievementManager.Achievement.ACHIEVEMENT_NAME)

Progress Achievements:
	AchievementManager.update(value, achievement_name)
"""

var target_values: Dictionary[A, float] = {
	A.MINERAL_AMOUNT: 1_000_000,
	A.MINERAL_MULTIPLIER: 10,
	A.CURSOR_SIZE: 200,
	A.SPEEDRUN: 100,
	A.CHARACTERS: 5,
	A.BROKE_MULTI_IN_1: 30,
	A.DAMAGE: 150,
	A.BREAK_ASTEROIDS: 100_000,
	A.DISCOVERED_ALL_MINERALS: 16.,
	
	A.STRONG_TRADE: 100_000,
	A.POTIONS: 3,
	A.ITEMS: 4,
	A.TERRIBLE_TRADE: 1,
	A.MERCHANT: 5,
	A.BAR_BUYOUT: 5,
	A.POWERUP_MULTI: 5,
	A.DRONE_LEVEL: 50,
	A.EVERY_ADJACENCY_BONUS: 10,
	A.HOTSPOTS: 3
}

const APP_ID := '4214860'

var active := false

func _init() -> void:
	OS.set_environment("SteamAppID", APP_ID)
	OS.set_environment("SteamGameID", APP_ID)

func _ready() -> void:
	Steam.steamInit()
	active = Steam.isSteamRunning()
	#print_debug(Steam.getFriendPersonaName(Steam.getSteamID()))
	#Steam.resetAllStats(true)
	#Steam.storeStats()
	
	if !active:
		return

func get_val(a: A) -> float:
	return target_values.get(a)

func unlock(a: A) -> void:
	if !active: return
	Steam.setAchievement(A.find_key(a))
	Steam.storeStats()

func update(a: A, v: float) -> void:
	if !active: return
	Steam.setStatInt(A.find_key(a) + "_STAT", int(ceil(v)))
	Steam.storeStats()

func updatef(a: A, v: float) -> void:
	if !active: return
	Steam.setStatFloat(A.find_key(a) + "_STAT", v)
	Steam.storeStats()

func increment(a: A, v: int = 1) -> void:
	if !active: return
	var s = Steam.getStatInt(A.find_key(a) + "_STAT")
	Steam.setStatInt(A.find_key(a) + "_STAT", s + v)
	Steam.storeStats()
