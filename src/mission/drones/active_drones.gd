extends Node2D

const DRONE_RECT := 16
const AMMO_FREQUENCY := 5
const SCREEN_CENTRE := Vector2(160, 90)

const DRONE_SCENE = preload("uid://bbubtjito320x")
const AMMO_BOX = preload("uid://b0f8x0wdjrtcy")

@export var drone_scripts: Dictionary[DroneEnums.DroneType, Script]
@onready var no_ammo: RichTextLabel = $NoAmmo

@onready var bullet_spawner: BulletSpawner = $"../BulletSpawner"
@onready var asteroids: Node2D = $"../AsteroidSpawner/Asteroids"
@onready var drones_pos: Area2D = $Drones

# this only exists so the area2d doesnt throw a warning
@onready var collision_shape_2d: CollisionShape2D = $Drones/CollisionShape2D

var drones: Array[Drone]

var empty_drones: Array[Drone]

var ammo_timer: Timer

var outline_colours: Array[Color]

func _ready() -> void:
	if GameManager.planet != Enums.Planet.VULCAN && GameManager.get_pizza_stat("pepperoni") == 0.: 
		queue_free() 
		return
	
	AchievementManager.unlock(AchievementManager.A.DRONE)
	
	ammo_timer = Timer.new()
	ammo_timer.timeout.connect(spawn_ammo_box)
	add_child(ammo_timer)
	ammo_timer.start(AMMO_FREQUENCY)
	
	spawn_drones(DroneManager.equipped_drones)
	
	collision_shape_2d.queue_free()

func apply_stat(d: Drone, h: HotspotManager.HotspotType, s: HotspotManager.StatType) -> void:
	var value = HotspotManager.get_stat(h, s)
	match s:
		HotspotManager.StatType.FIRE_RATE: d.fire_rate *= value
		HotspotManager.StatType.DAMAGE: d.damage *= value
		HotspotManager.StatType.AMMO_REGEN: d.ammo_regen += value
		HotspotManager.StatType.SPREAD: d.spread *= value
		HotspotManager.StatType.HOMING: d.homing_strength += value
		HotspotManager.StatType.PIERCE: d.pierce += int(ceil(value))
		HotspotManager.StatType.DOUBLE_SHOT: d.double_shot_chance += value
		HotspotManager.StatType.EXPLOSION: d.explosion_chance += value
		HotspotManager.StatType.BULLET_SIZE: d.bullet_size *= value
		HotspotManager.StatType.BOUNCES: d.bullet_bounces += int(ceil(value))
		HotspotManager.StatType.FREEZE_CHANCE: d.freeze_chance += value
		HotspotManager.StatType.LIGHTNING_CHANCE: d.lightning_chance += value
	

func remove_stat(d: Drone, h: HotspotManager.HotspotType, s: HotspotManager.StatType) -> void:
	var value = HotspotManager.get_stat(h, s)
	match s:
		HotspotManager.StatType.FIRE_RATE: d.fire_rate /= value
		HotspotManager.StatType.DAMAGE: d.damage /= value
		HotspotManager.StatType.AMMO_REGEN: d.ammo_regen -= value
		HotspotManager.StatType.SPREAD: d.spread /= value
		HotspotManager.StatType.HOMING: d.homing_strength -= value
		HotspotManager.StatType.PIERCE: d.pierce -= int(ceil(value))
		HotspotManager.StatType.DOUBLE_SHOT: d.double_shot_chance -= value
		HotspotManager.StatType.EXPLOSION: d.explosion_chance -= value
		HotspotManager.StatType.BULLET_SIZE: d.bullet_size /= value
		HotspotManager.StatType.BOUNCES: d.bullet_bounces -= int(ceil(value))
		HotspotManager.StatType.FREEZE_CHANCE: d.freeze_chance -= value
		HotspotManager.StatType.LIGHTNING_CHANCE: d.lightning_chance -= value
		

func apply_hotspot(hotspot_type: HotspotManager.HotspotType) -> void:
	drones_pos.material.set_shader_parameter("width", 1)
	
	outline_colours.append(HotspotManager.get_colours(hotspot_type).dark)
	drones_pos.material.set_shader_parameter("colors", outline_colours.map(func (x): return [x.r, x.g, x.b, x.a]))
	drones_pos.material.set_shader_parameter("colour_amount", float(outline_colours.size()))
	
	AchievementManager.update(AchievementManager.A.HOTSPOTS, outline_colours.size())
	
	for drone in drones:
		for stat in HotspotManager.current_stats[hotspot_type].keys():
			apply_stat(drone, hotspot_type, stat)

func remove_hotspot(hotspot_type: HotspotManager.HotspotType) -> void:
	outline_colours.erase(HotspotManager.get_colours(hotspot_type).dark)
	
	drones_pos.material.set_shader_parameter("colors", outline_colours.map(func (x): return [x.r, x.g, x.b, x.a]))
	drones_pos.material.set_shader_parameter("colour_amount", float(outline_colours.size()))
	
	if outline_colours.size() == 0:
		drones_pos.material.set_shader_parameter("width", 0)
	
	for drone in drones:
		for stat in HotspotManager.current_stats[hotspot_type].keys():
			remove_stat(drone, hotspot_type, stat)

func mission_ended() -> void:
	GameManager.update_drone_damage.emit(drones)
	#for d in drones:
		#print_debug(DroneEnums.DroneType.find_key(d.drone_type), ": ", d.damage_dealt)

func new_planet() -> void:
	ammo_timer.stop()
	
	var t = create_tween()
	t.tween_interval(5)
	t.finished.connect(drones_pos.hide)

func spawn_ammo_box() -> void:
	var new_box = AMMO_BOX.instantiate()
	var target_position = Vector2(
		[-1, 1].pick_random() * randi_range(30, 140), 
		randi_range(-70, 70))
	var initial_position = Vector2(
		cos(Vector2.ZERO.angle_to_point(target_position)) * 500,
		sin(Vector2.ZERO.angle_to_point(target_position)) * 500)
	
	add_child(new_box)
	new_box.opened.connect(func (): open_ammo_box(new_box))
	new_box.position = initial_position
	
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	t.tween_property(new_box, "position", target_position, 1)

func open_ammo_box(ammo_box: AmmoBox) -> void:
	ammo_box.queue_free()
	no_ammo.hide()
	empty_drones.clear()
	drones.map(func (x): x.add_ammo())

func apply_bonuses() -> void:
	for drone in drones:
		var drone_type = drone.drone_type
		var bonus = DroneManager.adjacency_bonuses.get(drone_type)
		if !bonus:
			continue
		
		var x = drone.drone_pos.x
		var y = drone.drone_pos.y
		
		match bonus.direction:
			AdjacencyBonus.Direction.ADJACENT:
				apply_bonus(x - 1, y, bonus)
				apply_bonus(x + 1, y, bonus)
				apply_bonus(x, y - 1, bonus)
				apply_bonus(x, y + 1, bonus)
			AdjacencyBonus.Direction.DIAGONAL:
				apply_bonus(x - 1, y - 1, bonus)
				apply_bonus(x + 1, y + 1, bonus)
				apply_bonus(x + 1, y - 1, bonus)
				apply_bonus(x - 1, y + 1, bonus)
			AdjacencyBonus.Direction.SURROUNDING:
				apply_bonus(x - 1, y, bonus)
				apply_bonus(x + 1, y, bonus)
				apply_bonus(x, y - 1, bonus)
				apply_bonus(x, y + 1, bonus)
				apply_bonus(x - 1, y - 1, bonus)
				apply_bonus(x + 1, y + 1, bonus)
				apply_bonus(x + 1, y - 1, bonus)
				apply_bonus(x - 1, y + 1, bonus)

func apply_bonus(x: int, y: int, bonus: AdjacencyBonus) -> void:
	var idx = drones.find_custom(
		func (a: Drone):
			return a.drone_pos.x == x && a.drone_pos.y == y
	)
	
	if idx == -1:
		return
	
	var d = drones[idx]
	
	match bonus.stat:
		DroneEnums.StatType.DAMAGE: d.damage += bonus.value
		DroneEnums.StatType.SPREAD: d.spread *= bonus.value
		DroneEnums.StatType.FIRE_RATE: d.fire_rate += bonus.value
		DroneEnums.StatType.BURN_DAMAGE: d.burn_dmg += bonus.value
		DroneEnums.StatType.BULLET_SPEED: d.bullet_speed += bonus.value
		DroneEnums.StatType.EXPLOSION_SIZE: d.explosion_chance += bonus.value
		DroneEnums.StatType.CRIT_CHANCE: d.double_shot_chance += bonus.value
		DroneEnums.StatType.HOMING_STRENGTH: d.homing_strength += bonus.value
		DroneEnums.StatType.PIERCE: d.pierce += bonus.value
			

func spawn_drones(drone_positions: Array[DronePosition]) -> void:
	var rect = RectangleShape2D.new()
	rect.size.x = 16
	rect.size.y = 16
	
	AchievementManager.update(AchievementManager.A.DRONES_AT_ONCE, drone_positions.size())
	
	for drone_pos in drone_positions:
		var drone_type = drone_pos.drone_stats.drone_type
		var new_drone = DRONE_SCENE.instantiate()
		new_drone.set_script(drone_scripts.get(drone_type))
		new_drone.set_stats(drone_pos.drone_stats)
		
		new_drone.position = Vector2(
			drone_pos.x * DRONE_RECT,
			drone_pos.y * DRONE_RECT
		)
		
		var collision_shape = CollisionShape2D.new()
		collision_shape.shape = rect
		collision_shape.position = new_drone.position
		drones_pos.add_child(collision_shape)
		
		if drone_pos.effect != null:
			drone_pos.effect.load_drone(new_drone)
		
		if DroneManager.get_drone_rarity(drone_type) == DroneManager.Rarity.LEGENDARY:
			AchievementManager.unlock(AchievementManager.A.LEGENDARY_DRONE)
		
		drones.append(new_drone)
		drones_pos.add_child(new_drone)
		
		new_drone.drone_pos = drone_pos
		new_drone.used_ammo.connect(func (): update_ammo(new_drone))
		new_drone.shot.connect(func (b): spawn_bullet(new_drone, b))
		new_drone.request_closest_asteroid.connect(func (): update_closest(new_drone))
	
	apply_bonuses()

func _process(_delta: float) -> void:
	var m = get_global_mouse_position()
	drones_pos.global_position = lerp(drones_pos.global_position, m, .1)

func spawn_bullet(d: Drone, bullet: Bullet) -> void:
	var pos = drones_pos.position + d.position
	# if statement just checks if sprite is flipped or not
	pos += d.shot_point.position * (
		Vector2(-1, 1) if d.drone.flip_h else Vector2.ONE)
	bullet_spawner.spawn_bullet_from_bullet(
		bullet, 
		pos,
		d.current_angle,
		d.homing_strength
	)
	
	update_ammo(d)

func update_ammo(d: Drone) -> void:
	if d.current_ammo == 0 && !empty_drones.has(d):
		empty_drones.append(d)
		
		var x = ""
		for drone in empty_drones:
			x += "[img]res://mission/drones/assets/body/" + \
			DroneEnums.DroneType.find_key(drone.drone_type).to_lower() + ".png[/img] "
		
		x += ("has" if empty_drones.size() == 1 else "have") + " no ammo!"
		no_ammo.text = x
		no_ammo.show()

func update_closest(drone: Drone) -> void:
	if drone.drone_type == DroneEnums.DroneType.SNIPER:
		drone.closest_asteroid = get_highest_value_asteroid()
	elif drone.drone_type == DroneEnums.DroneType.LASER && drone.get_meta("double_shot", false):
		drone.closest_asteroid = get_random_asteroid()
	else:
		drone.closest_asteroid = get_closest_asteroid(drone.global_position)

func get_highest_value_asteroid() -> Asteroid:
	var idx = 0
	var value = -INF
	
	if asteroids.get_child_count() == 0:
		return null
	
	for i in asteroids.get_child_count():
		var asteroid = asteroids.get_child(i) as Asteroid
		if asteroid.data.hits[asteroid.level] > value:
			idx = i
			value = asteroid.data.hits[asteroid.level]
	
	return asteroids.get_child(idx)

func get_closest_asteroid(pos: Vector2) -> Asteroid:
	var closest_idx = 0
	var closest_distance = INF
	
	if asteroids.get_child_count() == 0:
		return null
	
	for i in asteroids.get_child_count():
		var asteroid = asteroids.get_child(i)
		var distance = pos.distance_squared_to(asteroid.global_position)
		if distance < closest_distance:
			closest_idx = i
			closest_distance = distance
	
	return asteroids.get_child(closest_idx)

func get_random_asteroid() -> Asteroid:
	if asteroids.get_child_count() == 0:
		return null
	
	return asteroids.get_children().pick_random()
