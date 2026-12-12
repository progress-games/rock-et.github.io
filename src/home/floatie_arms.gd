extends TextureButton

const THUD = preload("uid://by71sepgw0y82")

const SHOW_ARMS := Vector2(17, 1)

@export var gradient: GradientTexture1D
@onready var floatie_arms_2: Sprite2D = $FloatieArms2

var hits = 5

func _ready() -> void:
	pressed.connect(hit)

func hit() -> void:
	var pos = get_global_mouse_position()
	
	var new_splash = THUD.instantiate() as GPUParticles2D
	add_child(new_splash)
	new_splash.process_material = new_splash.process_material.duplicate()
	new_splash.process_material.color_initial_ramp = gradient
	new_splash.global_position = pos
	new_splash.emitting = true
	new_splash.finished.connect(new_splash.queue_free)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.GRASS)
	
	hits -= 1
	
	if hits < -10:
		return
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
	
	if hits != 0:
		return
	
	hits = -100
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.FINISHED_SCAVENGE)
	AchievementManager.unlock(AchievementManager.A.FLOATIE_ARMS)
	GameManager.arms_found.emit()
	
	var t = create_tween()
	t.tween_property(floatie_arms_2, "position:y", 0, 1.)
	t.tween_property(floatie_arms_2, "modulate", Color.TRANSPARENT, 1.)
	
	
