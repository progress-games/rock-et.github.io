extends Node

## An array of which asteroids can spawn when and their associated data
var asteroids: Array[AsteroidData] = GameManager.asteroid_spawns

@onready var active_asteroids: Node2D = $Asteroids

const ASTEROID_SCENE := preload("res://mission/asteroid/asteroid.tscn")
const SPAWN_RATE := 0.23
const DESPAWN_RATE := 3.

var spawn_timer: Timer = Timer.new()

## despawns asteroids with an interval
var despawn_timer: Timer = null

var asteroid_spawns: Array
var progress: float = 0.
var increment: float = 0.01
var level_data: Array[LevelData]

# should probably replace this but whatever its being fucking annoying
@export var spawn_limits: Vector2

signal asteroid_spawned(asteroid: Asteroid)

## emitted once all asteroids have been deleted
signal cleaned_up()

func _ready() -> void:
	spawn_timer.timeout.connect(spawn_new_asteroid)
	add_child(spawn_timer)
	set_wait_time()
	
	asteroid_spawns = get_asteroids_spawns()
	
	call_deferred("spawn_new_asteroid", true)

func random_edge(first: bool = false, indent: int = 50) -> Dictionary:
	var edge = randi_range(1, 4) if !first else 3
	var result = {
		"position": Vector2(0, 0),
		"velocity": Vector2(0, 0)
	}
	# extents is w/2, h/2
	var size = spawn_limits / 2
	
	match edge: 
		1: # North
			result.position = Vector2(randf_range(-size.x + indent, size.x - indent), - size.y)
			result.velocity = Vector2(randf() - 0.5, 1)
		2: # East
			result.position = Vector2(size.x, randf_range(-size.y + indent, size.y - indent))
			result.velocity = Vector2(-1, randf() - 0.5)
		3: # South
			result.position = Vector2(randf_range(-size.x + indent, size.x - indent), size.y)
			result.velocity = Vector2(randf() - 0.5, -1)
		_: # West
			result.position = Vector2(- size.x, randf_range(-size.y + indent, size.y - indent))
			result.velocity = Vector2(1, randf() - 0.5)
	
	return result

func clean_up() -> void:
	despawn_timer = Timer.new()
	despawn_timer.wait_time = DESPAWN_RATE * (1. / active_asteroids.get_child_count())
	despawn_timer.one_shot = false
	despawn_timer.timeout.connect(despawn_asteroid)
	add_child(despawn_timer)
	despawn_timer.start()

func despawn_asteroid() -> void:
	var children: int = active_asteroids.get_child_count()
	
	if children == 0:
		cleaned_up.emit()
		return
	
	var asteroid = active_asteroids.get_child(0, children - 1) as Asteroid
	var new_particles = ParticleManager.get_particles(ParticleManager.ParticleType.ROCK_HIT)
	
	new_particles.global_position = asteroid.global_position
	get_parent().get_parent().get_parent().add_child(new_particles)
	new_particles.emitting = true
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BREAK_ROCK)
	asteroid.queue_free()

func set_wait_time() -> void:
	var base = SPAWN_RATE
	match GameManager.planet:
		Enums.Planet.DYRT:
			base *= 1 / GameManager.get_item_stat("binoculars", "asteroid_spawn")
			base *= 1 / StatManager.get_stat("more_asteroids").value
			AchievementManager.updatef(AchievementManager.A.ASTEROID_SPAWN_RATE, 
				GameManager.get_item_stat("binoculars", "asteroid_spawn") * StatManager.get_stat("more_asteroids").value)
		Enums.Planet.KRUOS: 
			base *= 0.7
			base *= 1 / DrinksManager.get_stat(DrinkModifier.ModifyingStat.ASTEROIDS)
			AchievementManager.updatef(AchievementManager.A.ASTEROID_SPAWN_RATE, DrinksManager.get_stat(DrinkModifier.ModifyingStat.ASTEROIDS))
		Enums.Planet.VULCAN: 
			base *= 0.6
	
	spawn_timer.start(base)

# spawn logic is at line 104
func spawn_new_asteroid(first: bool = false, position: Vector2 = Vector2.ZERO,
		level_override: int = -1, golden_asteroid: bool = false, boost: int = 250) -> Asteroid:
	if despawn_timer: return
	
	if randf() < GameManager.get_pizza_stat("capricciosa"):
		golden_asteroid = true
	
	var edge = random_edge(first, 50)
	
	var weight = randf()
	var level = randf()
	var pool = asteroid_spawns[min((1 / increment) - 1, floor(progress / increment))]
	
	# finds the index of the smallest weight that it still larger than ours
	var idx: int = Math.get_weighted_value(pool.weights, weight)
	var lvl: int = Math.get_weighted_value(pool.spawns[idx], level)
	var asteroid: AsteroidData = pool.order[idx]
	
	"""
	var lvl_data = level_data[idx]
	
	if asteroid.custom_level_data != null:
		lvl_data = asteroid.custom_level_data
	"""
	
	return spawn_asteroid(
		edge.position if position == Vector2.ZERO else position, 
		edge.velocity * boost, 
		lvl if level_override == -1 else level_override, 
		asteroid,
		golden_asteroid)

func spawn_asteroid(position: Vector2, velocity: Vector2, level: int, asteroid_data: AsteroidData, golden_asteroid: bool = false) -> Asteroid:
	var new_asteroid = ASTEROID_SCENE.instantiate()
	
	new_asteroid.data = asteroid_data
	new_asteroid.level = level
	new_asteroid.position = position
	new_asteroid.velocity = velocity
	new_asteroid.process_mode = Node.PROCESS_MODE_INHERIT
	new_asteroid.golden_asteroid = golden_asteroid
	
	asteroid_spawned.emit(new_asteroid)
	active_asteroids.call_deferred("add_child", new_asteroid)
	
	return new_asteroid

func break_asteroid(asteroid: Asteroid) -> void:
	var data: LevelData
	if asteroid.data.custom_level_data.size() == 0:
		data = level_data[asteroid.level]
	else:
		data = asteroid.data.custom_level_data[asteroid.level]
	
	for i in range(randi_range(data.pieces_min, data.pieces_max)):
		spawn_asteroid(asteroid.position, Math.random_vector(500), 
			max(0, asteroid.level - 1), asteroid.data)
		# boundary.lock_in(new_asteroid)
	
	var more_rocks = ceil(GameManager.powerup_modifiers[Powerup.PowerupType.MORE_ROCKS])
	if more_rocks > 0:
		GameManager.powerup_modifiers[Powerup.PowerupType.MORE_ROCKS] -= 1
		for i in range(5):
			spawn_asteroid(asteroid.position, Math.random_vector(50), 
				max(0, asteroid.level - 1), asteroid.data)
	
	GameManager.asteroid_broke.emit()
	# AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BREAK_ROCK)

"""
How spawning works: 
	[{order: [amethyst, topaz, ...], weights: [1, 0.5], spawns [[0.8, 0.2, 0, 0, 0], [], ...]}, ...]

generate a random number between 0 and 1 (weight)
generate a random number between 0 and 1 (level)

first get the progress (p) and increment (inc)
get spawn pool at position floor(p / inc) (spawn)
use weights to determine the idx of the spawning asteroid (i)
get the asteroid type at spawn.order[i] and use level to get level in spawn.spawns
"""

## get the spawn rates for this progress
func get_asteroid_spawns_progress(start: float, end: float, _progress: float, chromium: bool = false) -> Array: # Array[float]
	# deviation params for each level of asteroid (1-5)
	# https://www.desmos.com/calculator/7oi6klwo2i
	var params := [
		[0., 0.2, 0], # mean, sd, cutoff
		[0.3, 0.3, 0.01],
		[0.5, 0.3, 0.05],
		[0.7, 0.3, 0.3],
		[1.3, 0.2, 0.8]
	]
	
	if chromium:
		params = [
			[0., 0.2, 0], # mean, sd, cutoff
			[0.5, 0.3, 0.05],
			[0.8, 0.3, 0.2],
			[0.7, 0.3, 0.5],
			[1.3, 0.2, 0.8]
		]
	
	var width := end - start
	var x = (_progress - start) / width
	var sum = 0.
	
	var spawns: Array = []
	
	for param in params:
		if _progress < param[2] * width + start:
			spawns.append(sum)
		else:
			var v = Math.normal_value(x, param[0], param[1])
			spawns.append(v + sum)
			sum += v
	
	spawns = spawns.map(func (_x): return _x / sum)
	return spawns

## gets asteroid spawn rates for every progress incremented by 0.01 for 1 asteroid type
func get_asteroid_spawns(start: float, end: float, chromium: bool = false) -> Array: # Array[Array]
	var _progress := start
	var spawns = []
	var width := end - start
	
	for i in range(width / increment + 1):
		spawns.append(get_asteroid_spawns_progress(start, end, _progress, chromium))
		_progress += increment
	
	return spawns

## gets asteroid spawn rates for every progress incremented by 0.01 for all asteroid types
## input: [{mineral: amethyst, weight: weight, start: start, end: end}, ...]
## output: [{order: [amethyst, topaz, ...], weights: [1, 0.5], spawns [[0.8, 0.2, 0, 0, 0], [], ...]}, ...]
func get_asteroids_spawns() -> Array: # Array[Dictionary]
	var temp_spawns := []
	
	# for each asteroid, create:
	# [{data: AsteroidData, levels: [[0.8, 0.2, 0, 0, 0], [0.7, 0.2, ...], ...]}, ...]
	for asteroid in asteroids:
		temp_spawns.append({
			"data": asteroid as AsteroidData,
			"levels": get_asteroid_spawns(
				snapped(asteroid.start, increment), 
				snapped(asteroid.end, increment),
				asteroid.asteroid_type == Enums.Asteroid.CHROMIUM
			)
		})
	
	var spawns := []
	
	# loop for every increment we're going by (0.01 -> 100 loops)
	for i in range(1 / increment):
		# at this progress, these are the things that can spawn
		spawns.append({
			"order": [],
			"weights": [],
			"spawns": []
		})
		
		var weight_sum := 0
		
		for asteroid in temp_spawns:
			if i < asteroid.data.start / increment or i >= floor(asteroid.data.end / increment) \
			or GameManager.planet not in asteroid.data.planets:
				continue

			spawns[i].order.append(asteroid.data)
			spawns[i].weights.append(asteroid.data.weight + weight_sum)
			spawns[i].spawns.append(asteroid.levels[int(i - asteroid.data.start / increment)])
			weight_sum += asteroid.data.weight
		
		#if spawns[i].order.size() == 0:
			#push_error("Asteroid spawns is invalid at position: " + str(i * increment))
		
		spawns[i].weights = spawns[i].weights.map(func (x): return x / weight_sum)
	
	return spawns
