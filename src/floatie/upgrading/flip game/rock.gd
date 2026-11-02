extends TextureButton
class_name FlipRock

const ROCKS = [
	preload("uid://bth0wmhvyokb6"),
	preload("uid://d0omnmaxy07x4"),
	preload("uid://dogf8qc1g87mk")
]

const RARITY_HITS := {
	DroneManager.Rarity.COMMON: 5,
	DroneManager.Rarity.UNCOMMON: 11,
	DroneManager.Rarity.RARE: 22,
	DroneManager.Rarity.EPIC: 52,
	DroneManager.Rarity.LEGENDARY: 100,
}

const RARITY_COLOURS := {
	DroneManager.Rarity.UNCOMMON: [
		Color(0.086, 0.353, 0.298, 1.0),
		Color(0.137, 0.565, 0.388, 1.0),
		Color(0.118, 0.737, 0.451, 1.0)
	],
	DroneManager.Rarity.RARE: [
		Color(0.196, 0.2, 0.325, 1.0),
		Color(0.282, 0.29, 0.467, 1.0),
		Color(0.302, 0.396, 0.706, 1.0)
	],
	DroneManager.Rarity.EPIC: [
		Color(0.271, 0.161, 0.247, 1.0),
		Color(0.42, 0.243, 0.459, 1.0),
		Color(0.565, 0.369, 0.663, 1.0)
	],
	DroneManager.Rarity.LEGENDARY: [
		Color(0.984, 0.42, 0.114, 1.0),
		Color(0.969, 0.588, 0.09, 1.0),
		Color(0.976, 0.761, 0.169, 1.0)
	]
}

var has_nothing: bool = false
var drone_type: DroneEnums.DroneType
var scale_tween: Tween

var max_hits: float = 5.
var hits: float = max_hits

@onready var drone: TextureRect = $Drone
@onready var reward: GPUParticles2D = $Drone/Reward
@onready var cobweb: TextureRect = $cobweb

func _ready() -> void:
	material = material.duplicate()
	texture_normal = ROCKS.pick_random()
	mouse_entered.connect(hover)
	mouse_exited.connect(off_hover)
	
	cobweb.visible = has_nothing
	drone.visible = !has_nothing
	drone.modulate = Color(1, 1, 1, 0.3)
	reward.emitting = false
	if !has_nothing:
		drone.texture = DroneManager.get_drone_sprite(drone_type)
	
	var rarity = DroneManager.get_drone_rarity(drone_type)
	max_hits = RARITY_HITS[rarity]
	hits = max_hits
	if rarity != DroneManager.Rarity.COMMON:
		material.set_shader_parameter("replacement_colors", RARITY_COLOURS[rarity])

func hover() -> void:
	material.set_shader_parameter("width", 1)
	GameManager.set_mouse_state.emit(Enums.MouseState.PICKAXE)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)

func off_hover() -> void:
	material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func hit(damage: float) -> void:
	if hits <= 0:
		return
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PICKAXE)
	scale = Vector2.ONE * 1.5
	
	if scale_tween != null:
		scale_tween.kill()
	
	scale_tween = create_tween()
	scale_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	scale_tween.tween_property(self, "scale", Vector2.ONE, 0.5)
	hits -= snappedf(damage, .1)
	
	material.set_shader_parameter("progress", hits / max_hits)
	
	if hits <= 0.:
		break_rock()

func break_rock() -> void:
	var t = create_tween()
	t.tween_property(self, "self_modulate", Color.TRANSPARENT, 0.3)
	material.set_shader_parameter("modulate", Color.TRANSPARENT)
	drone.visible = !has_nothing
	reward.emitting = !has_nothing
	cobweb.modulate = Color.WHITE
	cobweb.tooltip_text = "cobweb (nothing)"
	if !has_nothing:
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.NEW_MINERAL)
	drone.modulate = Color.WHITE
	drone.tooltip_text = DroneEnums.DroneType.find_key(drone_type).to_lower() + " " + \
		"(" + DroneManager.Rarity.find_key(DroneManager.get_drone_rarity(drone_type)).to_lower() + ")"
