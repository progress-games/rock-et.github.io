extends Control

const SHIP_SPRITE_SHEET = preload("uid://db66aid67t7t8")

const SHIPS := [
	preload("uid://b163m2y1y75sn"),
	preload("uid://wb02aocnxpjt"),
	preload("uid://g1fdk8l6kxj2"),
	preload("uid://dc8ernhdw8s7t"),
	preload("uid://bysl1kbcbvyun"),
	preload("uid://rydgnqrryudj"),
	preload("uid://cbsvyiobhketq"),
	preload("uid://dmm2go2s7o88t"),
	preload("uid://ckgsbqvuoj1hi")
	
]

@onready var ship: TextureButton = $Blueprint/Ship
@onready var label: Label = $Label
@onready var done: Button = $Done
@onready var gpu_particles_2d: GPUParticles2D = $Blueprint/GPUParticles2D

var repairs: Array[Vector2] = []
var repairs_left := 0
var repair_size := 0.

func _ready() -> void:
	ship.mouse_entered.connect(ship_hover)
	ship.mouse_exited.connect(ship_off_hover)
	ship.pressed.connect(repair)
	
	done.pressed.connect(func (): hide(); gpu_particles_2d.emitting = false)
	
	reset_ship()

func reset_ship() -> void:
	repairs_left = StatManager.get_stat("ship_health").level + 5
	label.text = "0/" + str(repairs_left)
	repair_size = 1. / repairs_left + 0.1
	repairs.clear()
	ship.material.set_shader_parameter("repairs", repairs)
	ship.material.set_shader_parameter("repair_size", repair_size)
	ship.texture_normal = SHIPS[StatManager.get_stat("ship_health").level - 1]
	

func random_point() -> Vector2:
	var p = Vector2(randf(), randf())
	var max_runs = 50
	while (ship.texture_normal.get_image().get_pixel(p.x, p.y) == Color.TRANSPARENT || has_nearby_point(p, max_runs)) && max_runs > 0:
		p = Vector2(randf(), randf())
		max_runs -= 1
	return p

func has_nearby_point(p: Vector2, leniancy: int) -> bool:
	for p2 in repairs:
		if p.distance_to(p2) <= repair_size * (leniancy / 50.) * 64:
			return true
	return false

func start() -> void:
	show()
	reset_ship()

func repair() -> void:
	if repairs_left <= 0:
		return
	repairs.append(random_point())
	ship.material.set_shader_parameter("repairs", repairs)
	repairs_left -= 1
	label.text = str(repairs.size()) + "/" + str(repairs_left + repairs.size())
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
	ship.scale = Vector2.ONE * 0.8
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(ship, "scale", Vector2.ONE * 1.1, 0.1)
	
	if repairs_left <= 0:
		fix()

func fix() -> void:
	done.show()
	ship.material.set_shader_parameter("repair_size", 1.)
	gpu_particles_2d.show()
	gpu_particles_2d.emitting = true
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.REPAIRED)

func ship_hover() -> void:
	GameManager.set_mouse_state.emit(Enums.MouseState.HAMMER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.POP)
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(ship, "scale", Vector2.ONE * 1.1, 0.07)

func ship_off_hover() -> void:
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	var t = create_tween()
	t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_property(ship, "scale", Vector2.ONE, 0.04)
	
