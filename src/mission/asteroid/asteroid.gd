extends Area2D
class_name Asteroid

const BURN_TICK_RATE = 0.5
const SLOW_AMOUNT := 0.15
const LIGHTER_HITS := Color(0.498, 0.439, 0.541, 1.0)
const FORTIFIED := Color(0.608, 0.671, 0.698, 1.0)
const DEFAULT := Color(0.18, 0.133, 0.184, 1.0)
const MIN_SPEED = 50
const FRICTION = 0.9
const TEXTURE_DIMENSIONS = 38

const FROZEN := Color(0.302, 0.608, 0.902, 1.0)
const BURNING := Color("ff2a1f")
const GOLDEN_ASTEROID = preload("uid://cctmwiy64vhk8")

const CRIT_FADE := 0.5

@onready var sprite: Sprite2D = $Sprite2D
@onready var flash_sprite: Sprite2D = $Flash
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_bar: ColorRect = $HitBar
@onready var fortified: TextureRect = $Fortified

@onready var crit: Sprite2D = $Crit

var velocity := Vector2(0, 0)
var rotation_speed = randf_range(-3, 3)

var base_scale: Vector2
var hitflash: Timer
var frozen_timer: Timer

var burning_tick_rate: = 0.
var burning_damage: float = 0.
var burning_timer: Timer

@export var hitflash_dur: float

var hits: float
var level: int
var data: AsteroidData
var asteroid_type: Enums.Asteroid
var erraticness: float
var erratic_timer: Timer = Timer.new()
var lighten_hits: bool = false # lightens hitbar for darker bgs
var being_sucked: bool = false

# the dimensions of this asteroid
var true_size: Rect2

var crit_tween: Tween

var golden_asteroid: bool = false
var burning: bool = false
var frozen: bool = false
var broken: bool = false
var speed_mult: float = 1.

signal asteroid_broken(asteroid: Asteroid)

signal taken_burn_damage(amount: float)

func _ready() -> void:
	set_meta("asteroid", true)
	material = material.duplicate()

	#material.set_shader_parameter("width", 2.)
	if !golden_asteroid:
		_set_region()
	else:
		set_golden()
	erraticness = 1
	if GameManager.player.has_equipped("target_practice"):
		erraticness += 2
	erraticness += DrinksManager.get_stat(DrinkModifier.ModifyingStat.ERRATIC_ASTEROIDS)
	erraticness = min(11., erraticness)
	AchievementManager.update(AchievementManager.A.ERRATIC_ASTEROIDS, erraticness - 1.)
	
	lighten_hits = GameManager.lighten_hits
	
	hits = data.hits[level]
	asteroid_type = data.asteroid_type
	
	if GameManager.player.has_equipped("fortified"): 
		hits *= 1.51
	
	base_scale = sprite.scale
	z_index = 1
	
	if erraticness > 1:
		var t = Timer.new()
		t.timeout.connect(
			func ():
				erratic_timer.wait_time = max(1 / erraticness, .3)
				erratic_timer.timeout.connect(func ():
					if being_sucked: return
					velocity += Vector2(
						erraticness * randf_range(-30, 30),
						erraticness * randf_range(-30, 30) 
					)
				)
				add_child(erratic_timer)
				erratic_timer.start(1 / erraticness)
				t.queue_free()
		)
		add_child(t)
		t.start(.5)
	
	hitflash = Timer.new()
	hitflash.wait_time = hitflash_dur
	hitflash.one_shot = true
	hitflash.timeout.connect(reset_hitflash)
	add_child(hitflash)
	reset_hitflash()
	
	frozen_timer = Timer.new()
	frozen_timer.one_shot = true
	frozen_timer.timeout.connect(set_unfrozen)
	add_child(frozen_timer)

func set_frozen(dur: float = StatManager.get_stat("freeze_duration").value) -> void:
	sprite.modulate = FROZEN
	frozen = true
	
	frozen_timer.wait_time = dur
	frozen_timer.start()
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.FREEZE)

func set_unfrozen() -> void:
	sprite.modulate = Color.WHITE
	frozen = false

func start_burning(dmg: float) -> void:
	sprite.modulate = BURNING
	$Burning.visible = true
	burning = true
	burning_damage = max(burning_damage, dmg)

func show_crit() -> void:
	if crit_tween != null:
		crit_tween.kill()
	
	crit.position = Vector2(
		randf_range(-true_size.size.x / 2, true_size.size.x / 2),
		randf_range(-true_size.size.y / 2, true_size.size.y / 2)
	)
	crit.self_modulate = Color.WHITE
	
	crit_tween = create_tween()
	crit_tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	crit_tween.tween_property(crit, "self_modulate", Color.TRANSPARENT, CRIT_FADE)

func reset_hitflash() -> void:
	flash_sprite.hide()
	sprite.show()

func _process(delta: float) -> void:
	set_meta("pulled", false)
	if burning:
		burning_tick_rate -= delta
		if burning_tick_rate <= 0:
			hit(burning_damage)
			taken_burn_damage.emit(burning_damage)
			burning_tick_rate = BURN_TICK_RATE
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BURN)
	
	if frozen: return
	
	# no clue bruv
	var mult = speed_mult
	
	if velocity.length() > MIN_SPEED:
		velocity *= FRICTION
	
	position += velocity * delta * mult
	rotation += rotation_speed * delta * mult

func hit(strength: float, use_particles: bool = true) -> void:
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HIT_ROCK)
	
	if use_particles:
		sprite.hide()
		flash_sprite.show()
		
		hitflash.stop()
		hitflash.start()
		
		var new_particles = ParticleManager.get_particles(ParticleManager.ParticleType.ROCK_HIT)
		get_parent().get_parent().add_child(new_particles)
		new_particles.global_position = global_position
		new_particles.emitting = true
	
	hits -= (strength + 0.01) # don't ask
	
	hit_bar.visible = strength > 0 or hit_bar.visible
	hit_bar.material.set_shader_parameter("progress", hits / data.hits[level])
	
	if hits > data.hits[level] and hits < data.hits[level] * 1.5:
		fortified.visible = true
		hit_bar.color = FORTIFIED
		fortified.position = -Vector2(4, 4) - Vector2(0, collision_shape.shape.size.y)
	elif fortified.visible:
		fortified.visible = false
		hit_bar.color = LIGHTER_HITS if lighten_hits else DEFAULT
	
	if hits <= data.hits[level] * 0.02:
		broken = true
		AchievementManager.increment(AchievementManager.A.BREAK_ASTEROIDS)
		break_asteroid()

func break_asteroid() -> void:
	asteroid_broken.emit(self)
	hitflash.stop()
	queue_free()

func set_golden() -> void:
	sprite.texture = GOLDEN_ASTEROID
	
	speed_mult = 4.
	
	var i = sprite.texture.get_image().get_used_rect()
	var h = hit_bar
	var x = Vector2(10, 10)
	
	sprite.modulate = Color.WHITE
	flash_sprite.texture = sprite.texture
	flash_sprite.material = flash_sprite.material.duplicate()
	collision_shape.shape.size = i.size
	
	h.material = h.material.duplicate()
	
	h.position -= (Vector2(i.size) + x) / 2
	h.size = Vector2(i.size) + x
	if lighten_hits:
		h.color = LIGHTER_HITS

func _set_region() -> void:
	var region := Rect2(
		level * TEXTURE_DIMENSIONS,
		0,
		TEXTURE_DIMENSIONS,
		TEXTURE_DIMENSIONS
	)
	
	var texture = AtlasTexture.new()
	texture.atlas = data.texture
	texture.set_region(region)
	
	true_size = texture.get_image().get_used_rect()
	var h = hit_bar
	var x = Vector2(10, 10)
	
	sprite.texture = texture
	sprite.modulate = Color.WHITE
	flash_sprite.texture = texture
	flash_sprite.material = flash_sprite.material.duplicate()
	collision_shape.shape.size = true_size.size
	
	h.material = h.material.duplicate()
	
	h.position -= (Vector2(true_size.size) + x) / 2
	h.size = Vector2(true_size.size) + x
	if lighten_hits:
		h.color = LIGHTER_HITS
