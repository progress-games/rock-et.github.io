extends Control

const WHITE_OUTLINE = preload("uid://dstl4edni51y1")

@export var pizzas: Array[Pizza]

@onready var pizza_buttons: Array[TextureButton] = [
	$HBoxContainer/NinePatchRect/TextureButton, 
	$HBoxContainer/NinePatchRect2/TextureButton, 
	$HBoxContainer/NinePatchRect3/TextureButton, 
	$HBoxContainer/NinePatchRect4/TextureButton
]

@onready var shop: Array[Node] = [
	$NinePatchRect2, $HBoxContainer
]

@onready var price: Label = $PricePanel/HBoxContainer/Price

@onready var description: RichTextLabel = $HBoxContainer2/MarginContainer/MarginContainer2/Label

@onready var price_panel: NinePatchRect = $PricePanel
@onready var description_panel: HBoxContainer = $HBoxContainer2

@onready var speech_bubble_locked: SpeechBubble = $SpeechBubbleLocked
@onready var speech_bubble_unlocked: SpeechBubble = $SpeechBubbleUnlocked

func _ready() -> void:
	setup_pizzas()
	generate_fresh_delicious_pizzas()
	
	GameManager.day_changed.connect(func (_d): generate_fresh_delicious_pizzas())
	
	if GameManager.new_game_plus:
		speech_bubble_unlocked.show()
		$Smile.show()
		speech_bubble_unlocked.tree_exited.connect(
			shop.map.bind(func (x): x.show())
		)
	else:
		speech_bubble_locked.show()
		speech_bubble_locked.tree_exited.connect(
			func ():
				hide()
				visibility_changed.connect(hide)
		)


func setup_pizzas() -> void:
	var shader = ShaderMaterial.new()
	shader.shader = WHITE_OUTLINE
	
	for p in pizza_buttons:
		p.material = shader.duplicate()
		p.material.set_shader_parameter("width", 0)
		
		p.mouse_entered.connect(hover.bind(p))
		p.mouse_exited.connect(off_hover.bind(p))
		p.pressed.connect(buy_pizza.bind(p))

func generate_fresh_delicious_pizzas() -> void:
	var current_pizzas = []
	for p in pizza_buttons:
		p.set_meta("bought", false)
		
		var pizza = pizzas.pick_random()
		while pizza in current_pizzas:
			pizza = pizzas.pick_random()
		current_pizzas.append(pizza)
		
		p.set_meta("pizza", pizza)
		p.set_meta("price", 100 + randi_range(-20, 20))
		p.modulate = Color.WHITE
		p.texture_normal = pizza.texture

func hover(p: TextureButton) -> void:
	p.material.set_shader_parameter("width", 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)
	
	price_panel.show()
	description_panel.show()
	
	var pizza = p.get_meta("pizza")
	description.text = "[color=#2e222f]" + pizza.pizza_name + ": [/color][color=#9e4539]" + pizza.pizza_description
	price.text = str(p.get_meta("price"))

func off_hover(p: TextureButton) -> void:
	p.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	
	price_panel.hide()
	description_panel.hide()

func buy_pizza(p: TextureButton) -> void:
	if p.get_meta("bought") || !GameManager.can_afford(p.get_meta("price"), Enums.Mineral.GOLD): return
	p.modulate = Color.TRANSPARENT
	GameManager.bought_pizza.emit(p.get_meta('pizza'))
	GameManager.add_mineral.emit(Enums.Mineral.GOLD, p.get_meta("price"))
	
