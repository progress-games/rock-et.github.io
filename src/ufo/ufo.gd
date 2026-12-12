extends Control

@onready var item_selection: Control = $ItemSelection
@onready var smile: Sprite2D = $Smile

@onready var speech_bubble_locked: SpeechBubble = $SpeechBubbleLocked
@onready var speech_bubble_unlocked: SpeechBubble = $SpeechBubbleUnlocked

func _ready() -> void:
	if GameManager.new_game_plus:
		speech_bubble_unlocked.show()
		smile.show()
		speech_bubble_unlocked.tree_exited.connect(item_selection.show)
		return
	
	speech_bubble_locked.show()
	speech_bubble_locked.tree_exited.connect(hide)
