extends TextureButton

const ASTEROIDS := [
	preload("res://mission/asteroid/assets/amethyst.png"),
	preload("res://mission/asteroid/assets/kyanite.png"),
	preload("res://mission/asteroid/assets/larimar.png"),
	preload("res://mission/asteroid/assets/tugtupite.png"),
	preload("res://mission/asteroid/assets/quartz.png")
]

@onready var asteroid: Area2D = $Asteroid
@onready var asteroid_sprite: Sprite2D = $Asteroid/Asteroid
@onready var ship_collision: Area2D = $ShipCollision

var asteroids: Array[Area2D]

var hit_shader: Array[Array]

const ASTEROID_SPEED := 8

func _ready() -> void:
	pressed.connect(spawn_asteroid)
	
	ship_collision.area_entered.connect(bounce_asteroid)

func _process(delta: float) -> void:
	for i in range(asteroids.size() - 1, -1, -1):
		var a = asteroids[i]
		a.global_position = a.global_position.move_toward(global_position + Vector2(32, 32), ASTEROID_SPEED)
		
	hit_shader.map(func (x): x[2] += delta * 2.)
	hit_shader = hit_shader.filter(func (x): return x[2] <= 1.)
	material.set_shader_parameter("hits", hit_shader)

func bounce_asteroid(a: Area2D) -> void:
	asteroids.erase(a)
	
	var u = .1
	var f = .8
	
	var x = create_tween()
	x.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	x.tween_property(a, "position:x", a.position.x - 30, f)
	
	var y = create_tween()
	y.tween_property(a, "position:y", a.position.y - 20, u).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	y.tween_property(a, "position:y", a.position.y + 150, f).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	y.finished.connect(a.queue_free)
	
	rotation_degrees += 15
	var t = create_tween()
	t.tween_property(self, "rotation", 0, .1)
	
	SaveManager.loading_save = false
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HIT_SHIP)
	SaveManager.loading_save = true
	
	var o = (global_position - a.global_position + Vector2(64, 64)) / 64
	
	hit_shader.append(
		[
			1. - o.x,
			1. - o.y,
			.6
		]
	)
	
	
	a.collision_layer = 10
	a.collision_mask = 10

func random_edge() -> Vector2:
	var angle = randf_range(0, 2 * PI)
	return Vector2(-10, 90) + Vector2(randi_range(0, 40), 180 * sin(angle))

func spawn_asteroid() -> void:
	asteroid_sprite.texture = asteroid_sprite.texture.duplicate_deep()
	asteroid_sprite.texture.atlas = ASTEROIDS.pick_random()
	
	var new_asteroid = asteroid.duplicate()
	new_asteroid.global_position = random_edge()
	new_asteroid.visible = true
	new_asteroid.set_meta("hit_ship", false)
	
	add_sibling(new_asteroid)
	asteroids.append(new_asteroid)
	
	SaveManager.loading_save = false
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ROCK_CLICK)
	SaveManager.loading_save = true
	
