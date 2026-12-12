extends SubViewportContainer

@onready var speech_bubble_click_effects: SpeechBubble = $"../SpeechBubbleClickEffects"

var hovering := false

func _ready() -> void:
	mouse_entered.connect(
		func ():
			hovering = true
			GameManager.set_mouse_state.emit(Enums.MouseState.HOVER_DRAG)
	)
	mouse_exited.connect(
		func ():
			hovering = false
			GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	)
	#GameManager.add_mineral.emit(Enums.Mineral.QUARTZ, 1000)
	
	ClickEffectManager.effect_upgraded.connect(replace_click_effect, CONNECT_ONE_SHOT)

func replace_click_effect(e: ClickEffectManager.ClickType) -> void:
	if !is_instance_valid(speech_bubble_click_effects):
		return
	
	var s: String
	match e:
		ClickEffectManager.ClickType.AUTOCLICK: s = "an autoclicking area"
		ClickEffectManager.ClickType.EXPLOSION: s = "an explosion"
		ClickEffectManager.ClickType.BLACKHOLE: s = "a blackhole"
	
	speech_bubble_click_effects.text_lines[5].text =\
		speech_bubble_click_effects.text_lines[5].text.replace("[CLICK_EFFECT]", s)
	
