extends Control

const COLOUR_REPLACEMENT = preload("uid://d1sjv3im4myv3")
const SMOKE = preload("uid://bvauyy1gmkio2")
const OUT = Color("3e3546")
var shader: ShaderMaterial

signal all_on

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	shader = ShaderMaterial.new()
	shader.shader = COLOUR_REPLACEMENT
	shader.set_shader_parameter("original_colors", [
		Color("#f9c22b"),
		Color("#fbff86")
	])
	shader.set_shader_parameter("replacement_colors", [OUT, OUT])
	
	setup_houses()

func toggle_house(h: TextureButton) -> void:
	var lights_on = h.get_child(0).emitting
	if lights_on:
		h.get_child(0).emitting = false
		h.material.set_shader_parameter("replacement_colors", [OUT, OUT])
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUTTON_DOWN)
	else:
		h.get_child(0).emitting = true
		h.material.set_shader_parameter("replacement_colors", [Color("#f9c22b"),Color("#fbff86")])
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUTTON_UP)
	
	if get_children().all(func (x): return x.get_child(0).emitting):
		all_on.emit()

func setup_houses() -> void:
	for house in get_children():
		house.material = shader.duplicate()
		house.pressed.connect(toggle_house.bind(house))
