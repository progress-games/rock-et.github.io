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
@export var demo_planet: Enums.Planet

@onready var demo: Label = $Menu/RocketPixel/Demo

var bg_speed: float = 120

@onready var bg: Sprite2D = $EndlessBg
@onready var bg_2: Sprite2D = $EndlessBg2

@onready var menu: Control = $Menu

@onready var new_game: TextureButton = $Menu/HBoxContainer/TextureButton
@onready var new_game_text: Label = $Menu/HBoxContainer/TextureButton/Label

@onready var continue_game: TextureButton = $Menu/HBoxContainer/TextureButton2
@onready var credits: TextureButton = $Menu/HBoxContainer/TextureButton3
@onready var settings: TextureButton = $Menu/HBoxContainer/TextureButton4
@onready var quit: TextureButton = $Menu/Quit

@onready var settings_screen: Control = $Menu/Settings

@onready var rocket_pixel: TextureButton = $Menu/RocketPixel
@onready var h_box_container: HBoxContainer = $Menu/HBoxContainer

@onready var save_info: HBoxContainer = $SaveInfo

@onready var planet: TextureRect = $SaveInfo/Planet
@onready var endless_save: TextureRect = $SaveInfo/EndlessSave
@onready var day: Label = $SaveInfo/Calendar/Day

@onready var menu_music: AudioStreamPlayer2D = $AudioStreamPlayer2D

func _ready() -> void:
	menu_music.volume_linear = Settings.get_setting(Settings.SettingType.MUSIC_VOLUME) / 100.
	Settings.setting_updated.connect(
		func (s: Settings.SettingType, v: Variant):
			if s == Settings.SettingType.MUSIC_VOLUME:
				menu_music.volume_linear = v / 100.
	)
	
	Settings.load_settings()
	
	demo.visible = demo_mode
	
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
	
	new_game_text.text = "new game" + \
		(" +" if Settings.get_setting(Settings.SettingType.UNLOCKED_NG) else "")
	
	rocket_pixel.pressed.connect(
		func ():
			SaveManager.loading_save = false
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUTTON_DOWN)
			SaveManager.loading_save = true
			var t = create_tween()
			t.tween_method(set_rocket_pixel_scale, rocket_pixel.scale, rocket_pixel.scale * .9, 0.1)
			t.tween_method(set_rocket_pixel_scale, rocket_pixel.scale * .9, rocket_pixel.scale * 1.05, 0.5)
	)

func set_rocket_pixel_scale(s: Vector2) -> void:
	rocket_pixel.scale = s

func setup_continue_game() -> void:
	var save = SaveManager.get_save()
	
	if (save.planet != demo_planet && demo_mode):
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
					
					new.ready.connect(func (): 
						queue_free()
						Settings.load_settings()
						SaveManager.demo_mode = demo_mode
					)
					get_parent().add_child(new)
			)
	)

func hover_button(c: Control) -> void:
	c.material.set_shader_parameter("width", 1)
	SaveManager.loading_save = false
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.HOVER)
	SaveManager.loading_save = true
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
	
			new.default_planet = demo_planet if demo_mode else Enums.Planet.DYRT
			new.skip_opening = false
			new.demo_mode = demo_mode
			new.loading_save = false
			new.skip_tutorial = false
			new.galaxy_demo = false
			
			new.ready.connect(func (): queue_free(); Settings.load_settings())
			get_parent().add_child(new)
	)

func _process(delta: float) -> void:
	bg.position.y += delta * bg_speed
	bg_2.position.y += delta * bg_speed

	if bg_speed > 0:
		move_bg_down(bg, bg_2)
		move_bg_down(bg_2, bg)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hit"):
		bg_speed = 2000
		var t = create_tween()
		t.tween_property(self, "bg_speed", 120, 1.)
		
		SaveManager.loading_save = false
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UFO_FLY_IN)
		SaveManager.loading_save = true

func move_bg_down(b: Sprite2D, b2: Sprite2D) -> void:
	if b.position.y >= end_bg_pos + 30:
		b.position.y = b2.position.y - b2.texture.get_height()
