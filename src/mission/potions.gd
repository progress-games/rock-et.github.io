extends HBoxContainer

const MEGA_ROCK = preload("uid://82ymh3grsnry")

const ASTEROID_STORM_INTERVAL := 0.05
const ASTEROID_STORM_AMOUNT := 100
const COLLECT_ALL_MULT := 10
const GATLING_CLICK = 50
const GATLING_CLICK_DUR = 10
const GOLD_RUSH_DUR = 15
const SUPERSIZE_TIMER = 8
const SUPERNOVA_SIZE = 4
const SUPERNOVA_PULL = 3
const FRENZY_DUR = 5

@onready var potions: Array[TextureRect] = [
	$TextureRect, 
	$TextureRect2, 
	$TextureRect3
]

@onready var asteroid_spawner: Node2D = $"../AsteroidSpawner"
@onready var mineral_spawner: MineralSpawner = $"../MineralSpawner"
@onready var click_effect_spawner: Node2D = $"../ClickEffectSpawner"

var timed_out: bool = false

var initial_mineral_value := 0.

var timers: Array[Timer]

func _ready() -> void:
	visible = GameManager.player.equipped_potions.size() > 0
	
	initial_mineral_value = StatManager.get_stat("mineral_value").value
	
	setup_potions()

func setup_potions() -> void:
	for i in range(GameManager.player.equipped_potions.size()):
		var potion_name = GameManager.player.equipped_potions[i]
		var potion_type = GameManager.player.all_potions[potion_name]
		potions[i].texture = potion_type.texture
		potions[i].set_meta("potion", potion_name)
	
	potions.map(func (x): if !x.has_meta("potion"): x.set_meta("used", true); x.visible = false)

func _input(event: InputEvent) -> void:
	for i in range(potions.size()):
		if !potions[i]: continue
		var p = potions[i]
		if event.is_action_pressed("potion slot " + str(i+1)) and !p.get_meta("used", false):
			trigger_potion(p.get_meta("potion"))
			p.modulate = Color(1, 1, 1, 0.2)
			p.set_meta("used", true)
			GameManager.player.use_potion(p.get_meta("potion"))

func after(dur: float, f: Callable, one_shot: bool = true) -> Timer:
	var t = Timer.new()
	t.wait_time = dur
	t.one_shot = one_shot
	t.timeout.connect(func (): f.call(); timers.erase(t))
	add_child(t)
	timers.append(t)
	t.start()
	
	return t

func clean_up() -> void:
	for timer in timers:
		timer.stop()
		timer.timeout.emit()
		timer.queue_free()
	
	timed_out = true
	timers.clear()

func trigger_potion(potion_name: String) -> void:
	if timed_out: return
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.GULP)
	var effect_mult = GameManager.get_item_stat("mad_scientist", "potion_multiplier")
	match potion_name:
		"asteroid_storm":
			var t = after(ASTEROID_STORM_INTERVAL, asteroid_spawner.spawn_new_asteroid, false)
			after(ASTEROID_STORM_AMOUNT * ASTEROID_STORM_INTERVAL * effect_mult, t.queue_free)
		"frenzy":
			#var v = StatManager.get_stat("mineral_value").value
			StatManager.get_stat("mineral_value").value *= (10. * effect_mult)
			
			after(FRENZY_DUR, func (): 
				StatManager.get_stat("mineral_value").value /= (10. * effect_mult))
		"gatling_click":
			GameManager.autoclick_potion = 50. * effect_mult
			
			after(GATLING_CLICK_DUR, func (): GameManager.autoclick_potion = 0.)
		"gold_rush":
			mineral_spawner.gold_rush = true
			
			after(GOLD_RUSH_DUR * effect_mult, func (): mineral_spawner.gold_rush = false)
		"supernova":
			var s = ClickEffectManager.stats[ClickEffectManager.ClickType.BLACKHOLE]
			s[ClickEffectManager.StatType.PULL] += SUPERNOVA_PULL * effect_mult
			var diff = SUPERSIZE_TIMER - s[ClickEffectManager.StatType.DURATION]
			s[ClickEffectManager.StatType.DURATION] += diff * effect_mult
			
			var b: Node2D = click_effect_spawner.spawn_click_effect(ClickEffectManager.ClickType.BLACKHOLE)
			b.mission_scale = Vector2.ONE * SUPERNOVA_SIZE * effect_mult
			b.global_position = Vector2(320, 180) / 2
			b._update_size(SUPERNOVA_SIZE)
			b.update_blackhole_scale(SUPERNOVA_SIZE)
			
			after(SUPERSIZE_TIMER, 
			func(): 
				s[ClickEffectManager.StatType.PULL] -= SUPERNOVA_PULL * effect_mult
				s[ClickEffectManager.StatType.DURATION] -= diff * effect_mult)
		"supersize":
			GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] += 3 * effect_mult
			after(SUPERSIZE_TIMER, func (): GameManager.powerup_modifiers[Powerup.PowerupType.SIZE_UP] -= 3 * effect_mult)
		"mega_rock":
			var rock: Asteroid = asteroid_spawner.spawn_new_asteroid()
			rock.sprite.texture = MEGA_ROCK
			rock.linear_velocity *= 0.4
			
			rock.hits = 100
			rock.collision_layer = 0
			
			var i = MEGA_ROCK.get_image().get_used_rect()
			var h = rock.hit_bar
			var x = Vector2(40, 40)
			
			rock.sprite.modulate = Color.WHITE
			rock.flash_sprite.texture = MEGA_ROCK
			rock.flash_sprite.material = rock.flash_sprite.material.duplicate()
			rock.collision_shape.shape.size = MEGA_ROCK.get_size()
			
			h.material = h.material.duplicate()
			
			h.position -= (Vector2(i.size) + x) / 2
			h.size = Vector2(i.size) + x
			h.material.set_shader_parameter("inner", 0.47)
	
	AchievementManager.update(AchievementManager.A.POTIONS, timers.size())
