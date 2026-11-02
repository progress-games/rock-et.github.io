extends Node2D

const WIDTH = 20
const HOTSPOT = preload("uid://b8adqyhb3vxjy")
const READY = Color(0.137, 0.565, 0.388, 1.0)
const NOT_READY = Color(0.91, 0.231, 0.231, 1.0)

const SLOTS := [
	preload("uid://dm3rhsu16y4uk"),
	preload("uid://bq76q6sphmyq0"),
	preload("uid://br5vvw6as5n5q")
]

var cooldowns: Dictionary[HotspotManager.HotspotType, float] = {
	HotspotManager.HotspotType.RAMPAGE: 0.,
	HotspotManager.HotspotType.PRECISION: 0.,
	HotspotManager.HotspotType.CHAOS: 0.,
}

@onready var bars: Dictionary[HotspotManager.HotspotType, Array] = {
	HotspotManager.HotspotType.RAMPAGE: [
		$Cooldowns/Rampage/ColorRect2/ColorRect, $Cooldowns/Rampage/ColorRect2/ColorRect2
	],
	HotspotManager.HotspotType.PRECISION: [
		$Cooldowns/Precision/ColorRect2/ColorRect, $Cooldowns/Precision/ColorRect2/ColorRect2
	],
	HotspotManager.HotspotType.CHAOS: [
		$Cooldowns/Chaos/ColorRect2/ColorRect, $Cooldowns/Chaos/ColorRect2/ColorRect2
	]
}

@onready var keys: Dictionary[HotspotManager.HotspotType, TextureRect] = {
	HotspotManager.HotspotType.RAMPAGE: $Cooldowns/Rampage/TextureRect, 
	HotspotManager.HotspotType.PRECISION: $Cooldowns/Precision/TextureRect, 
	HotspotManager.HotspotType.CHAOS: $Cooldowns/Chaos/TextureRect
}

@onready var tabs: Dictionary[HotspotManager.HotspotType, TextureRect] = {
	HotspotManager.HotspotType.RAMPAGE: $Cooldowns/Rampage, 
	HotspotManager.HotspotType.PRECISION: $Cooldowns/Precision, 
	HotspotManager.HotspotType.CHAOS: $Cooldowns/Chaos
}

var order: Array[HotspotManager.HotspotType]

func _ready() -> void:
	if HotspotManager.unlocked_hotspots.is_empty(): 
		queue_free()
		return
	
	setup_order()

func setup_order() -> void:
	for i in range(HotspotManager.unlocked_hotspots.size()):
		var hotspot_type = HotspotManager.unlocked_hotspots[i]
		tabs[hotspot_type].show()
		keys[hotspot_type].texture = SLOTS[i]
		order.append(hotspot_type)

func _process(delta: float) -> void:
	for hotspot in cooldowns.keys():
		if !HotspotManager.is_unlocked(hotspot): continue
		cooldowns[hotspot] = min(1, 
			cooldowns[hotspot] + delta * (1 / HotspotManager.get_stat(hotspot, HotspotManager.StatType.COOLDOWN))
		)
		update_cooldown(hotspot)

func update_cooldown(h: HotspotManager.HotspotType) -> void:
	bars[h][0].size.x = cooldowns[h] * WIDTH
	bars[h][1].size.x = WIDTH - cooldowns[h] * WIDTH - 1
	bars[h][1].position.x = cooldowns[h] * WIDTH + 2
	
	bars[h][0].color = NOT_READY if cooldowns[h] < 1 else READY

func _input(event: InputEvent) -> void:
	for i in range(order.size()):
		var slot_name = "potion slot " + str(i + 1)
		if event.is_action_pressed(slot_name) && cooldowns[order[i]] >= 1:
			spawn_hotspot(order[i])
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BEEPING)

func random_edge() -> Dictionary:
	var edge = randi_range(1, 4)
	var indent = 20
	var result = {}
	match edge: 
		1: # North
			result.set("position", Vector2(randf_range(-160 + indent, 160 - indent), -90))
			result.set("direction", Vector2(0, 1))
		2: # East
			result.set("position", Vector2(160, randf_range(-90 + indent, 90 - indent)))
			result.set("direction", Vector2(-1, 0))
		3: # South
			result.set("position", Vector2(randf_range(-160 + indent, 160 - indent), 90))
			result.set("direction", Vector2(0, -1))
		_: # West
			result.set("position", Vector2(-160, randf_range(-90 + indent, 90 - indent)))
			result.set("direction", Vector2(1, 0))
	
	return result

func spawn_hotspot(h: HotspotManager.HotspotType) -> void:
	var new_hotspot = HOTSPOT.instantiate() as Hotspot
	new_hotspot.set_hotspot(h)
	cooldowns[h] = 0.
	
	var edge = random_edge()
	new_hotspot.position = edge.position
	new_hotspot.direction = edge.direction
	add_child(new_hotspot)
