extends Node
class_name MineralSpawner

var player := GameManager.player
var MINERAL_SCENE := preload("res://mission/mineral/mineral.tscn")
var level_data: Array[LevelData]

## minerals
var minerals: Dictionary[Enums.Mineral, AtlasTexture]

var gold_rush: bool = false

signal mineral_spawned(mineral: Mineral)

func _ready() -> void:
	for mineral in Enums.Mineral.keys():
		if !GameManager.mineral_data[Enums.Mineral[mineral]].droppable: continue
		var tex = AtlasTexture.new()
		tex.atlas = load("res://mission/mineral/assets/" + mineral.to_lower() + ".png")
		minerals.set(Enums.Mineral[mineral], tex)

## calculate the olivine that should be spawned from this click
func calculate_olivine(asteroid: Node) -> void:
	var colour = GameManager.player.hit_strength
	GameManager.player.olivine_fragments += \
		StatManager.get_stat(colour + "_yield").value * \
		get_mineral_value()
	
	if GameManager.player.olivine_fragments >= 1:
		var olivine = floor(GameManager.player.olivine_fragments)
		var change = _calc_change(olivine)
		
		for value in change:
			var amount = change[value]
			for i in range(amount):
				_spawn_mineral(asteroid.position, Math.random_vector(500), Enums.Mineral.OLIVINE, value)
		
		GameManager.player.olivine_fragments -= olivine

func spawn_bauxite(asteroid: Asteroid, amount: int) -> void:
	for i in range(amount):
		_spawn_mineral(asteroid.position, Math.random_vector(500), Enums.Mineral.BAUXITE, 1)

func get_mineral_value() -> float:
	var v = 1.
	v *= StatManager.get_stat("mineral_value").value
	v *= GameManager.get_item_stat("fortified", "mineral_multiplier")
	v *= (GameManager.get_pizza_stat("al taglio") + 1)
	v *= DrinksManager.get_stat(DrinkModifier.ModifyingStat.MINERAL_VALUE)
	
	if GameManager.using_hitbar:
		v *= StatManager.get_portion_power(GameManager.player.hit_strength, "mineral")
	AchievementManager.updatef(AchievementManager.A.MINERAL_MULTIPLIER, v) 
	#if GameManager.powerup_modifiers[Powerup.PowerupType.DOUBLE_MINERALS] > 0:
		#v *= 2.
		#GameManager.powerup_modifiers[Powerup.PowerupType.DOUBLE_MINERALS] -= 1
	
	return v

func spawn_minerals(asteroid: Asteroid) -> void:
	var data: LevelData
	if asteroid.data.custom_level_data.size() == 0:
		data = level_data[asteroid.level]
	else:
		data = asteroid.data.custom_level_data[asteroid.level]
	
	var fling_strength = 250
	var value_multipliers = get_mineral_value()
	
	for mineral in asteroid.data.drops:
		var total = randi_range(data.minerals_min, data.minerals_max) * value_multipliers
		if asteroid.golden_asteroid: 
			total *= 10.
		total = int(ceil(total))
		var change = _calc_change(total)
		for value in change:
			var amount = change[value]
			for i in range(amount):
				_spawn_mineral(asteroid.position, Math.random_vector(fling_strength), mineral, value)
	
	if randf() <= DrinksManager.get_stat(DrinkModifier.ModifyingStat.DIAMOND_CHANCE):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
		var change = _calc_change(randi_range(1, 3))
		for value in change:
			var amount = change[value]
			for i in range(amount):
				_spawn_mineral(asteroid.position, Math.random_vector(fling_strength), Enums.Mineral.DIAMOND, value)
	
	if randf() <= DrinksManager.get_stat(DrinkModifier.ModifyingStat.COIN_CHANCE):
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
		var change = _calc_change(randi_range(1, 3))
		for value in change:
			var amount = change[value]
			for i in range(amount):
				_spawn_mineral(asteroid.position, Math.random_vector(fling_strength), Enums.Mineral.COIN, value)
	
	
	if GameManager.player.equipped_items.has("pickaxe"):
		var pickaxe = GameManager.player.equipped_items["pickaxe"]
		if randf() <= pickaxe.get_value("gold_chance"):
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
			var change = _calc_change(pickaxe.get_value("gold_amount"))
			for value in change:
				var amount = change[value]
				for i in range(amount):
					_spawn_mineral(asteroid.position, Math.random_vector(fling_strength), Enums.Mineral.GOLD, value)


func _spawn_mineral(position: Vector2, velocity: Vector2, mineral: Enums.Mineral, value: int) -> void:
	var new_mineral = MINERAL_SCENE.instantiate()
	new_mineral.position = position
	new_mineral.linear_velocity = velocity
	new_mineral.angular_velocity = randf_range(-30, 30)
	new_mineral.mineral = mineral if !gold_rush else Enums.Mineral.GOLD
	new_mineral.value = value
	new_mineral.mineral_tex = minerals.get(mineral if !gold_rush else Enums.Mineral.GOLD)
	call_deferred("add_child", new_mineral)
	
	mineral_spawned.emit(new_mineral)

func collect_all(mult: float = GameManager.get_item_stat("harvesting", "mineral_multiplier")) -> void:
	for child in get_children():
		var mineral = child as Mineral
		mineral.value *= mult
		GameManager.collect_mineral.emit(mineral)
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.MINERAL_PICKUP)
		mineral.queue_free()

func _calc_change(amount: int) -> Dictionary[int, int]:
	var values: Array[int] = [1, 10, 100, 1000, 10000]
	var change: Dictionary[int, int] = {1: 0, 10: 0, 100: 0, 1000: 0, 10000: 0}
	
	_calc_chance_aux(amount, values, change)
	return change

func _calc_chance_aux(n: int, values: Array[int], change: Dictionary[int, int]) -> Dictionary[int, int]:
	var back = values.back()
	
	if len(values) == 1:
		change[back] += n
		return change
	
	if n == back:
		change[back] += 1
		return change
	
	if n > back:
		change[back] += n / back
		n /= back
		values.pop_back()
		return _calc_chance_aux(n, values, change)
	
	if n < back:
		values.pop_back()
		return _calc_chance_aux(n, values, change)

	push_error("change not calculated correctly")
	return change
