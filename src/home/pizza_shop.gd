extends TextureButton

@onready var trees: TextureButton = $"../Trees/TextureButton9"
@onready var pizza_shop: Control = $"../../../../Popups/PizzaShop"

var show_tween: Tween

func _ready() -> void:
	mouse_entered.connect(hover)
	mouse_exited.connect(off_hover)
	pressed.connect(show_shop)
	GameManager.state_changed.connect(hide_shop)
	disabled = true
	
	trees.pressed.connect(reveal.call_deferred)

func show_shop() -> void:
	if modulate != Color.WHITE: return
	
	if show_tween: show_tween.kill()
	show_tween = create_tween()
	show_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	show_tween.tween_property(pizza_shop, "position", Vector2(0, 0), .35)
	GameManager.show_minerals([Enums.Mineral.GOLD])
	GameManager.state_changed.emit(Enums.State.PIZZA_SHOP)

func hide_shop(s: Enums.State) -> void:
	if s != Enums.State.HOME:
		return
	if show_tween: show_tween.kill()
	show_tween = create_tween()
	pizza_shop.show()
	show_tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	show_tween.tween_property(pizza_shop, "position", Vector2(320, 0), .25)

func hover() -> void:
	if modulate != Color.WHITE: return
	
	material.set_shader_parameter("width", 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)

func off_hover() -> void:
	if modulate != Color.WHITE: return
	
	material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func reveal() -> void:
	if trees.get_meta("hits") > 0:
		return

	var t = create_tween()
	t.tween_property(self, "modulate", Color.WHITE, 0.5)
	t.finished.connect(func (): hover(); disabled = false)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.NEW_MINERAL)
	trees.hide()
	
	if GameManager.new_game_plus:
		return
	
	pressed.connect(func (): hide(); trees.show())
