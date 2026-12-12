extends Control

const BOTH_HANDS = preload("uid://bl8044wi07il0")

@onready var speech_bubble_arms: SpeechBubble = $SpeechBubbleArms
@onready var floatie: TextureRect = $"../Floatie"
@onready var scavenging: Control = $"../Scavenging"


func _ready() -> void:
	GameManager.arms_found.connect(show_arms)

func show_arms() -> void:
	speech_bubble_arms.show()
	floatie.texture = BOTH_HANDS
	scavenging.hide()
	speech_bubble_arms.tree_exited.connect(scavenging.show)
