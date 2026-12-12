extends TextureButton

const THUD = preload("uid://by71sepgw0y82")

func _ready() -> void:
	pressed.connect(jump)

func jump() -> void:
	var pos = get_global_mouse_position()
	
	var new_splash = THUD.instantiate()
	add_child(new_splash)
	new_splash.global_position = pos
	new_splash.emitting = true
	new_splash.finished.connect(new_splash.queue_free)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.GRASS)
