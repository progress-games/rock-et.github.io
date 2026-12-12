extends Node2D

## Each determines the spawn pool to draw from
@export var increment: float = 0.01

## An constant array of pieces data and mineral drops for each level
var level_data: Array[LevelData] = GameManager.level_data

## A dictionary with any weight multipliers 
var weights: Dictionary[Enums.Asteroid, float]

var duration_timer: Timer = Timer.new()
var using_timer := false
var clicks_left: int = ClickEffectManager.clicks + DrinksManager.get_stat(DrinkModifier.ModifyingStat.CLICKS)
var boxing_hits: int
var click_timer = 0.

var distance: float = 0
var progress: float = 0
var fuel_amount: float = 0

const CLICK_BOX = preload("uid://by200eutp0c4c")

const CLICK_BOOST := 5 # px moved in 1s after click
const TIME_AFTER_CLICKS := 2
const CORUNDUM_EFFECT := 2
const LIGHTNING_SCENE = preload("res://mission/effects/lightning/lightning.tscn")
const DAY_RECAP := preload("res://common/ui/day_recap/day_recap.tscn")
const MULTI_HIT = preload("uid://bylmv31upyu40")
const CORUNDUM_GAIN = preload("uid://cikl7i827i533")
const CORUNDUM_LOSS = preload("uid://btke86pdvdmjf")
const MULTIHIT_REFINED = preload("uid://ci7cdc5j3dopv")

@onready var clicks_left_ui: HBoxContainer = $UI/ClicksLeft
@onready var clicks_left_label: Label = $UI/ClicksLeft/Label
@onready var fuel_bar: ColorRect = $UI/FuelBar
@onready var countdown: Label = $Countdown
@onready var boxing_gloves: TextureRect = $UI/BoxingGloves
@onready var stopwatch: TextureRect = $UI/Stopwatch
@onready var spawners: Dictionary[String, Node2D] = {
	"asteroid": $AsteroidSpawner,
	"mineral": $MineralSpawner,
	"powerup": $PowerupSpawner,
	"click_effect": $ClickEffectSpawner,
	"bullets": $BulletSpawner
}
@onready var potions: HBoxContainer = $Potions
@onready var progress_bar: Control = $Progress
@onready var active_drones: Node2D = $ActiveDrones

@onready var ship: Area2D = $Ship

## timeout all timers when they leave the scene
var timers: Array[Timer]

## flips to true when there's a multihit, then the next asteroid hit will spawn a multi hit, then it will flip to false
var spawn_multi_hit: bool = false

var spawn_hit_bar: bool = false

## frequency at which to deduct autoclicks
var autoclick_interval: float = 1.

## current px/s recieved from clicking
var current_click_boost: float = 0

func _enter_tree() -> void:
	$AsteroidSpawner.increment = increment
	$AsteroidSpawner.level_data = level_data
	$MineralSpawner.level_data = level_data
	$Countdown.visible = false

func _ready() -> void:
	spawners.asteroid.asteroid_spawned.connect(asteroid_spawned)
	GameManager.asteroid_hit.connect(asteroid_hit)
	
	GameManager.set_mouse_state.emit(Enums.MouseState.MISSION)
	GameManager.play.connect(func(): get_tree().paused = false)
	GameManager.pause.connect(func(): get_tree().paused = true)
	GameManager.multi_hit.connect(func (): spawn_multi_hit = true)
	
	GameManager.mission_aborted.connect(mission_ended)
	
	GameManager.boost.connect(func (p: float):
		distance += p * GameManager.planet_distance
	)
	
	GameManager.time_added.connect(add_time)
	GameManager.music_changed.connect(func (_s): new_planet())
	setup_duration()
	
	stopwatch.visible = false
	boxing_gloves.visible = GameManager.player.has_equipped("boxing_gloves")
	if GameManager.player.has_equipped("boxing_gloves"):
		boxing_hits = GameManager.get_item_stat("boxing_gloves", "hits")
		boxing_gloves.material.set_shader_parameter("progress", 1)
	
	GameManager.player.scientist_disabled = GameManager.planet != Enums.Planet.DYRT

## determines whether we're using clicks or timer
func setup_duration() -> void:
	clicks_left_ui.visible = false
	fuel_bar.visible = false
	
	if GameManager.planet == Enums.Planet.DYRT:
		duration_timer.wait_time = StatManager.get_stat("fuel_capacity").value
		duration_timer.timeout.connect(mission_ended)
		add_child(duration_timer)
		duration_timer.start()
		
		fuel_amount = duration_timer.time_left
		
		fuel_bar.visible = true
		using_timer = true
		
		if GameManager.player.has_equipped("stopwatch"):
			var t = Timer.new()
			t.wait_time = duration_timer.wait_time - 5
			t.timeout.connect(
				func ():
					stopwatch.visible = true
					AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.STOPWATCH)
					StatManager.get_stat("mineral_value").value *= \
						GameManager.get_item_stat("stopwatch", "mineral_multiplier")
					var t2 = Timer.new()
					t2.wait_time = 4.9
					t2.timeout.connect(
						func (): 
							StatManager.get_stat("mineral_value").value /= \
						GameManager.get_item_stat("stopwatch", "mineral_multiplier")
					)
					add_child(t2)
					t2.start()
			)
			add_child(t)
			t.start()
	
	if GameManager.planet == Enums.Planet.KRUOS:
		clicks_left_label.text = str(clicks_left)
		clicks_left_ui.visible = true
	
	if GameManager.planet == Enums.Planet.VULCAN:
		ship.broken.connect(mission_ended)

func new_planet() -> void:
	duration_timer.paused = true
	countdown.hide()
	spawners.mineral.collect_all()
	spawners.asteroid.clean_up()
	GameManager.hide_inventory.emit()
	if is_instance_valid(active_drones):
		active_drones.new_planet()
	
	spawners.asteroid.cleaned_up.connect(queue_free)

func mission_ended() -> void:
	if GameManager.player.equipped_items.has("harvesting"):
		spawners.mineral.collect_all()
	
	countdown.visible = false
	potions.clean_up()
	$UI.visible = false
	
	match GameManager.planet:
		Enums.Planet.KRUOS:
			spawners.powerup.clean_up()
		Enums.Planet.VULCAN:
			GameManager.update_drone_damage.emit($ActiveDrones.drones)
			active_drones.mission_ended()
	
	GameManager.pause.emit()
	GameManager.pause_locked = true
	GameManager.mission_ended.emit()
	GameManager.state_changed.connect(func (_s): queue_free())

func _process(delta: float) -> void:
	distance += StatManager.get_stat("thruster_speed").value * delta + \
		(GameManager.current_click_boost) * delta
	
	progress_bar.update_distance(distance)
	
	if (distance / GameManager.planet_distance) - progress >= increment:
		progress = distance / GameManager.planet_distance
		spawners.asteroid.progress = progress if progress < 1 else 0.85
		GameManager.lighten_hits = progress > 0.28
	
	if using_timer:
		update_fuel()
	
	if GameManager.planet == Enums.Planet.KRUOS:
		click_timer += delta
		if click_timer >= GameManager.KRUOS_CLICK_TIMER:
			spawn_particles(ParticleManager.ParticleType.LOSE_CLICK, get_global_mouse_position())
			clicked_on_kruos(false)
		
		#if GameManager.powerup_modifiers[Powerup.PowerupType.AUTOCLICK] > 0:
			#autoclick_interval -= GameManager.powerup_modifiers[Powerup.PowerupType.AUTOCLICK] * delta
			#
			#if autoclick_interval <= 0:
				#clicked_on_kruos(false)
				#autoclick_interval = 1.

func update_fuel() -> void:
	countdown.visible = duration_timer.time_left <= 5
	if duration_timer.time_left <= 5:
		if countdown.text != str(int(ceil(duration_timer.time_left))):
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.COUNTDOWN)
		countdown.text = str(int(ceil(duration_timer.time_left)))
		countdown.add_theme_color_override(
			"font_color", 
			Color.TRANSPARENT.lerp(Color.WHITE, lerp(1, 0, duration_timer.time_left/5)))
	
	if !fuel_bar.visible: return
	
	var fuel_left: float = (duration_timer.time_left / StatManager.get_stat("fuel_capacity").value)
	fuel_amount = fuel_amount * .95 + fuel_left * .05
	fuel_bar.get_child(0).text = str(snappedf(duration_timer.time_left, 0.1)) + "s"
	
	if fuel_left > fuel_amount:
		fuel_bar.material.set_shader_parameter("waveColour", Color(0.118, 0.737, 0.451, 1.0))
		fuel_bar.material.set_shader_parameter("lineColour", Color(0.137, 0.565, 0.388, 1.0))
	else:
		fuel_bar.material.set_shader_parameter("waveColour", Color(0.918, 0.31, 0.212, 1.0))
		fuel_bar.material.set_shader_parameter("lineColour", Color(0.702, 0.22, 0.192, 1.0))
	
	fuel_bar.material.set_shader_parameter("progress", fuel_amount)

func asteroid_spawned(asteroid: Asteroid) -> void:
	asteroid.asteroid_broken.connect(spawners.asteroid.break_asteroid)
	asteroid.asteroid_broken.connect(spawners.mineral.spawn_minerals)

func asteroid_hit(asteroid: Asteroid, hit_data: HitData) -> void:
	if asteroid.broken: return
	
	var damage = StatManager.get_stat("hit_strength").value * GameManager.click_multiplier * hit_data.damage_mult
	
	if GameManager.player.has_discovered_state(Enums.State.SCIENTIST) and !GameManager.player.scientist_disabled and\
	(!GameManager.zen_mode || Input.is_action_pressed("hitbar")):
		spawners.mineral.calculate_olivine(asteroid)
		
		var colour = GameManager.player.hit_strength
		if colour == "blue":
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.CRITICAL_HIT)
	
		damage *= StatManager.get_portion_power(colour, "damage")
	
	
	if GameManager.player.combo_amount != 0:
		damage += GameManager.player.combo_amount * GameManager.get_item_stat("combo", "damage_multiplier")
	
	if boxing_gloves.visible:
		damage *= GameManager.get_item_stat("boxing_gloves", "damage_multiplier")
		boxing_hits -= 1
		boxing_gloves.material.set_shader_parameter("progress", float(boxing_hits)
			/ float(GameManager.get_item_stat("boxing_gloves", "hits")))
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PUNCH)
	
		boxing_gloves.visible = boxing_hits > 0
		spawn_particles(ParticleManager.ParticleType.BOXING_GLOVES, asteroid.global_position)
	
	var armour = StatManager.get_stat("armour").value # fuel lost per corundum hit
	if asteroid.asteroid_type == Enums.Asteroid.CORUNDUM && armour > 0:
		add_time(-armour)
		spawn_particles(ParticleManager.ParticleType.CORUNDUM_HIT, asteroid.global_position)
	
	if spawn_multi_hit:
		var p = spawn_particles(ParticleManager.ParticleType.MULTI_HIT, asteroid.global_position)
		spawn_multi_hit = false
		if GameManager.player.has_equipped("refined_tech"):
			p.texture = MULTIHIT_REFINED
	
	if randf() <= StatManager.get_stat("freeze_chance").value && GameManager.planet == Enums.Planet.KRUOS:
		asteroid.set_frozen()
	
	if hit_data.freeze_dur > 0:
		asteroid.set_frozen(hit_data.freeze_dur)
	
	if hit_data.burn_dur > 0:
		asteroid.start_burning(hit_data.burn_damage)
	
	if randf() < GameManager.get_pizza_stat("meatball"):
		asteroid.start_burning(.5)
	
	if randf() < GameManager.get_pizza_stat("meatlovers"):
		spawners.powerup.spawn_lasers(1)
	
	if randf() < hit_data.bauxite_chance:
		spawners.mineral.spawn_bauxite(asteroid, 3)
	
	if randf() < hit_data.crit_chance:
		damage *= 3.
		asteroid.show_crit()
	
	damage *= DrinksManager.get_stat(DrinkModifier.ModifyingStat.HIT_STRENGTH)
	damage *= (1. + GameManager.get_pizza_stat("aussie"))
	
	AchievementManager.update(AchievementManager.A.DAMAGE, damage)
	
	asteroid.hit(damage)

	var new_particles = ParticleManager.get_particles(ParticleManager.ParticleType.BAR_HIT)
	new_particles.damage = damage
	$Effects.add_child(new_particles)
	new_particles.global_position = asteroid.global_position
	new_particles.emitting = true
	
	if randf() < hit_data.tephra_chance:
		spawners.bullets.spawn_tephra(asteroid)
	
	if randf() < hit_data.explosion_chance + GameManager.get_pizza_stat("deep dish"):
		create_explosion(asteroid)
	
	if asteroid.hits <= 0:
		if randf() < GameManager.get_pizza_stat("ortalana"):
			spawners.bullet.spawn_ortalana(asteroid)
		if randf() < StatManager.get_stat("shard_chance").value && GameManager.planet == Enums.Planet.KRUOS:
			spawners.bullets.spawn_shards(asteroid)
		if randf() < hit_data.life_steal_chance:
			GameManager.add_ship_hp(StatManager.get_stat("dp_life_steal").value)
	
	_chain_lightning(
		asteroid,
		StatManager.get_stat("lightning_chance").value * hit_data.lightning_chance_multiplier + \
		DrinksManager.get_stat(DrinkModifier.ModifyingStat.LIGHTNING_CHANCE) + \
		hit_data.lightning_chance_increase,
		StatManager.get_stat("lightning_damage").value * StatManager.get_stat("hit_strength").value +
		hit_data.lightning_damage_increase
	)

func create_explosion(a: Asteroid) -> void:
	var new = CLICK_BOX.instantiate()
	new.click_effect = ClickEffectManager.ClickType.EXPLOSION
	add_child.call_deferred(new)
	new.global_position = a.global_position
	new.lighten_borders = false
	
	new.damage_override = 20.
	new.size_override = 3.

func spawn_particles(particle_type: ParticleManager.ParticleType, pos: Vector2) -> GPUParticles2D:
	var new_particles = ParticleManager.get_particles(particle_type)
	$Effects.add_child(new_particles)
	new_particles.global_position = pos
	new_particles.emitting = true
	return new_particles

func add_time(x: float) -> void:
	if !fuel_bar.visible: return
	var new_time = min(StatManager.get_stat("fuel_capacity").value, duration_timer.time_left + x)
	if new_time > 0: 
		duration_timer.start(new_time)
	else: 
		duration_timer.timeout.emit()

func _chain_lightning(asteroid: Asteroid, chance: float, dmg: float, hit: Array[Area2D] = []) -> void:
	if randf() > chance:
		return
	AchievementManager.increment(AchievementManager.A.LIGHTNING)
	var idx = randi_range(0, spawners.asteroid.active_asteroids.get_child_count() - 1)
	var closest = spawners.asteroid.active_asteroids.get_child(idx) as Asteroid
	
	if closest != null:
		closest.hit(dmg)
		var lightning_chain = LIGHTNING_SCENE.instantiate()
		lightning_chain.from = asteroid.position
		lightning_chain.to = closest.position
		lightning_chain.duration = 1.
		$Effects/Lightning.add_child(lightning_chain)
		
		if len(hit) + 1 < StatManager.get_stat("lightning_length").value:
			hit.append(asteroid)
			_chain_lightning(closest, chance, dmg, hit)

func _out_of_clicks() -> void: GameManager.out_of_clicks.emit()

func _input(event: InputEvent) -> void:
	spawn_hit_bar = true
	
	if GameManager.planet == Enums.Planet.KRUOS && clicks_left > 0:
		if event.is_action_pressed("hit") || event.is_action_pressed("hitbar"):
			clicked_on_kruos()

func clicked_on_kruos(boosted: bool = true) -> void:
	clicks_left -= 1
	clicks_left_label.text = str(clicks_left)
	click_timer = 0
	
	if boosted:
		spawners.click_effect.clicked()
		var particles = ParticleManager.get_particles(ParticleManager.ParticleType.SPEED_BOOST)
		particles.emitting = true
		particles.one_shot = true
		particles.position = Vector2(0, -100)
		particles.lifetime = 1
		particles.finished.connect(func (): particles.queue_free())
		$Effects.add_child(particles)
	
		GameManager.click_boosted.emit()
	
	if clicks_left == 0:
		call_deferred("_out_of_clicks")
		duration_timer.wait_time = TIME_AFTER_CLICKS
		duration_timer.timeout.connect(mission_ended)
		add_child(duration_timer)
		duration_timer.start()
		using_timer = true
