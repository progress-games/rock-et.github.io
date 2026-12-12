extends Control

const THUD = preload("uid://by71sepgw0y82")

@export var click_areas: Dictionary[TextureButton, ClickArea]

func _ready() -> void:
	click_areas.keys().map(
		func (x):
			x.pressed.connect(hit.bind(x))
	)

func hit(t: TextureButton) -> void:
	var pos = get_global_mouse_position()
	
	var new_splash = THUD.instantiate() as GPUParticles2D
	add_child(new_splash)
	new_splash.process_material = new_splash.process_material.duplicate()
	new_splash.process_material.color_initial_ramp = click_areas[t].gradient
	new_splash.global_position = pos
	new_splash.emitting = true
	new_splash.finished.connect(new_splash.queue_free)
	
	AudioManager.create_audio(click_areas[t].sfx)
	
