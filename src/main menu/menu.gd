extends Control

const HOME = preload("uid://caflix1epxvyf")

const MENU_POS := 0.
const SETTINGS_POS := -320.
const START_POS := Vector2(-120, -19)

const SAVE_HIDDEN := -111
const SAVE_SHOW := 9

const PLANETS := {
	Enums.Planet.DYRT: preload("uid://ck74mkycj3ify"),
	Enums.Planet.KRUOS: preload("uid://bugv5d5xb4fcf"),
	Enums.Planet.VULCAN: preload("uid://dncrmtma0o1p4")
}

@export var starting_bg_pos: int
@export var end_bg_pos: int
@export var demo_mode: bool = true

var bg_speed: float = 120

@onready var bg: Sprite2D = $EndlessBg
@onready var bg_2: Sprite2D = $EndlessBg2

@onready var menu: Control = $Menu

@onready var new_game: TextureButton = $Menu/HBoxContainer/TextureButton
@onready var continue_game: TextureButton = $Menu/HBoxContainer/TextureButton2
@onready var credits: TextureButton = $Menu/HBoxContainer/TextureButton3
@onready var settings: TextureButton = $Menu/HBoxContainer/TextureButton4
@onready var quit: TextureButton = $Menu/Quit

@onready var settings_screen: Control = $Menu/Settings

@onready var rocket_pixel: TextureRect = $Menu/RocketPixel
@onready var h_box_container: HBoxContainer = $Menu/HBoxContainer

@onready var save_info: HBoxContainer = $SaveInfo

@onready var planet: TextureRect = $SaveInfo/Planet
@onready var endless_save: TextureRect = $SaveInfo/EndlessSave
@onready var day: Label = $SaveInfo/Calendar/Day

func _ready() -> void:
	new_game.mouse_entered.connect(hover_button.bind(new_game))
	new_game.mouse_exited.connect(off_hover_button.bind(new_game))
	new_game.pressed.connect(start_new_game)
	
	if SaveManager.save_exists():
		setup_continue_game()
	
	credits.mouse_entered.connect(hover_button.bind(credits))
	credits.mouse_exited.connect(off_hover_button.bind(credits))
	
	settings.mouse_entered.connect(hover_button.bind(settings))
	settings.mouse_exited.connect(off_hover_button.bind(settings))
	settings.pressed.connect(show_settings)
	settings_screen.return_pressed.connect(hide_settings)
	
	quit.mouse_entered.connect(hover_button.bind(quit))
	quit.mouse_exited.connect(off_hover_button.bind(quit))
	quit.pressed.connect(get_tree().quit)

func setup_continue_game() -> void:
	var save = SaveManager.get_save()
	
	if save.planet != Enums.Planet.DYRT && demo_mode:
		return
	
	continue_game.show()
	
	continue_game.mouse_entered.connect(hover_button.bind(continue_game))
	continue_game.mouse_exited.connect(off_hover_button.bind(continue_game))
	
	endless_save.visible = save.endless_mode
	day.text = str(save.day)
	planet.texture = PLANETS.get(save.planet)
	
	continue_game.mouse_entered.connect(func ():
		hover_button(continue_game)
		var t = create_tween()
		t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(save_info, "position:x", SAVE_SHOW, 0.2)
	)
	
	continue_game.mouse_exited.connect(func ():
		off_hover_button(continue_game)
		var t = create_tween()
		t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(save_info, "position:x", SAVE_HIDDEN, 0.2)
	)
	
	continue_game.pressed.connect(
		func ():
			var p = tween_ship()
			settings_screen.hide()
			
			p.finished.connect(
				func ():
					var new = HOME.instantiate()
					
					new.skip_opening = true
					new.demo_mode = demo_mode
					new.loading_save = true
					new.skip_tutorial = false
					new.galaxy_demo = false
					new.default_planet = save.planet
					
					new.ready.connect(queue_free)
					get_parent().add_child(new)
			)
	)

func hover_button(c: Control) -> void:
	c.material.set_shader_parameter("width", 1)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	GameManager.set_mouse_state.emit(Enums.MouseState.HOVER)

func off_hover_button(c: Control) -> void:
	c.material.set_shader_parameter("width", 0)
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func show_settings() -> void:
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(menu, "position:x", SETTINGS_POS, 0.3)

func hide_settings() -> void:
	var t = create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(menu, "position:x", MENU_POS, 0.3)

func set_child_modulate(m: Color) -> void:
	rocket_pixel.material.set_shader_parameter("color", m)
	h_box_container.modulate = m
	rocket_pixel.modulate = m
	quit.modulate = m

func tween_ship() -> Tween:
	var t = create_tween()
	t.tween_method(set_child_modulate, Color.WHITE, Color.TRANSPARENT, 1.)
	
	var p = create_tween()
	p.tween_property(menu, "position", START_POS, 1.5)
	
	return p

func start_new_game() -> void:
	new_game.disabled = true
	continue_game.disabled = true
	settings.disabled = true
	credits.disabled = true
	quit.disabled = true
	
	settings_screen.hide()
	
	var p = tween_ship()
	
	p.finished.connect(
		func ():
			var new = HOME.instantiate()
	
			new.default_planet = Enums.Planet.DYRT
			new.skip_opening = false
			new.demo_mode = demo_mode
			new.loading_save = false
			new.skip_tutorial = false
			new.galaxy_demo = false
			
			new.ready.connect(queue_free)
			get_parent().add_child(new)
	)

func _process(delta: float) -> void:
	bg.position.y += delta * bg_speed
	bg_2.position.y += delta * bg_speed

	if bg_speed > 0:
		move_bg_down(bg, bg_2)
		move_bg_down(bg_2, bg)

func move_bg_down(b: Sprite2D, b2: Sprite2D) -> void:
	if b.position.y >= end_bg_pos + 30:
		b.position.y = b2.position.y - b2.texture.get_height()
