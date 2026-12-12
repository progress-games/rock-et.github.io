extends Control

@onready var bar: Control = $Bar
@onready var tab: Control = $Tab

@onready var bar_button: TextureButton = $Tabs/Bar
@onready var tab_button: TextureButton = $Tabs/Tab

@onready var selected: Sprite2D = $Tabs/Selected

func _ready() -> void:
	bar_button.mouse_entered.connect(on_hover.bind(bar_button))
	bar_button.mouse_exited.connect(off_hover.bind(bar_button))
	bar_button.pressed.connect(toggle_visible.bind(bar, tab))
	
	tab_button.mouse_entered.connect(on_hover.bind(tab_button))
	tab_button.mouse_exited.connect(off_hover.bind(tab_button))
	tab_button.pressed.connect(toggle_visible.bind(tab, bar))
	
	visibility_changed.connect(toggle_visible.bind(bar, tab))

func toggle_visible(a: Control, b: Control) -> void:
	if !a.visible && !b.visible: return
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.POP)
	a.show()
	a.scale = Vector2.ONE * 1.2
	
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(a, "scale", Vector2.ONE, 0.3)
	
	b.hide()
	if a == bar: selected.position = Vector2(35, -27)
	else: selected.position = Vector2(10, -27)

func on_hover(c: Control) -> void:
	c.material.set_shader_parameter("width", 1)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)

func off_hover(c: Control) -> void:
	c.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
