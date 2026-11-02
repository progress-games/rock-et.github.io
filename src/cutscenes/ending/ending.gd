extends Node2D

@export var starting_bg_pos: int
@export var end_bg_pos: int

var bg_speed: float

@onready var bg: Sprite2D = $BG/BG
@onready var bg_2: Sprite2D = $BG/BG2

@onready var bg_elements: Node2D = $BG
@onready var characters: Node2D = $BG/Characters/Characters

@onready var windah: Sprite2D = $BG/Characters/Windah

@onready var rocket_logo: Sprite2D = $RocketLogo

@onready var credits: Label = $Credits
@onready var button: Button = $Button


func _ready() -> void:
	GameManager.game_ended.connect(play)
	#play()

func play() -> void:
	show()
	bg_speed = StatManager.get_stat("vulcan_thruster_speed").value
	
	var speed = create_tween()
	speed.tween_interval(6)
	speed.tween_property(self, "bg_speed", 2000, 7)
	speed.finished.connect(zoom)
	
	characters.get_children().map(func (x): x.modulate = Color.TRANSPARENT)
	
	button.pressed.connect(get_tree().quit)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ENGINE)
	after(0.86, func (): AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ENGINE), false)

func after(secs: float, f: Callable, one_shot: bool = true) -> void:
	var t = Timer.new()
	t.wait_time = secs
	t.one_shot = one_shot
	t.timeout.connect(f)
	add_child(t)
	t.start()

func zoom() -> void:
	var s = create_tween()
	s.tween_property(bg_elements, "scale", Vector2.ONE * 24, 3)
	
	var p = create_tween()
	p.tween_property(bg_elements, "position", Vector2(-3674, -1856), 3)
	p.finished.connect(fade_window)

func fade_window() -> void:
	var m = create_tween()
	m.tween_property(windah, "modulate", Color(1, 1, 1, 0.2), 2)
	m.finished.connect(
		func ():
			var t = create_tween()
			t.tween_method(pop_sprite, 11, 0, 6)
	)
	
	var x = create_tween()
	x.tween_interval(13)
	x.tween_property(windah, "modulate", Color.WHITE, 6)
	x.finished.connect(zoom_out)

func zoom_out() -> void:
	var p = create_tween()
	p.tween_property(bg_elements, "position", Vector2(-388, -121), 3)
	
	var s = create_tween()
	s.tween_property(bg_elements, "scale", Vector2.ONE * 2.5, 3)
	s.finished.connect(play_credits)

func play_credits() -> void:
	var m = create_tween()
	m.tween_property(rocket_logo, "modulate", Color.WHITE, 3)
	m.finished.connect(
		func ():
			credits.show()
			button.show()
	)
	GameManager.state = Enums.State.HOME
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func pop_sprite(i: int) -> void:
	var s = characters.get_child(i)
	if s.modulate != Color.TRANSPARENT:
		return
	
	var m = create_tween()
	m.tween_property(s, "modulate", Color.WHITE, 1.)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.POP)
	
	var p = create_tween()
	p.tween_property(s, "position:y", s.position.y - 10, 0.2)
	p.tween_property(s, "position:y", s.position.y, 0.4)
	

func _process(delta: float) -> void:
	bg.position.y += delta * bg_speed
	bg_2.position.y += delta * bg_speed

	if bg_speed > 0:
		move_bg_down(bg, bg_2)
		move_bg_down(bg_2, bg)

func move_bg_down(b: Sprite2D, b2: Sprite2D) -> void:
	if b.position.y >= end_bg_pos + 30:
		b.position.y = b2.position.y - b2.texture.get_height()
