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

@onready var credits: RichTextLabel = $UI/Credits
@onready var button: Button = $UI/Button
@onready var calendar_days: Label = $UI/Button/Calendar/Label

@onready var credit_scroll: AnimationPlayer = $UI/Credits/AnimationPlayer

@onready var found: HBoxContainer = $UI/Found
@onready var stuff: Array[TextureRect] = [
	$UI/Found/TextureRect, 
	$UI/Found/TextureRect2, 
	$UI/Found/TextureRect3
]

@export var discovered_states: Dictionary[Enums.State, Sprite2D]

@onready var thanks: RichTextLabel = $UI/Thanks

var sprites_to_show: Array[Sprite2D]

func _ready() -> void:
	GameManager.game_ended.connect(play)
	#play()

func play() -> void:
	show()
	bg_speed = StatManager.get_stat("vulcan_thruster_speed").value
	
	for s in discovered_states.keys():
		#if !GameManager.player.has_discovered_state(s):
			#continue
		sprites_to_show.append(discovered_states.get(s))
	
	var speed = create_tween()
	speed.tween_interval(6)
	speed.tween_property(self, "bg_speed", 2000, 7)
	speed.finished.connect(zoom)
	
	characters.get_children().map(func (x): x.modulate = Color.TRANSPARENT)
	
	button.pressed.connect(GameManager.exit_game.emit)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ENGINE)
	after(0.86, func (): AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.ENGINE), false)
	
	calendar_days.text = str(GameManager.day)
	
	AchievementManager.unlock(AchievementManager.A.WIN)
	if GameManager.new_game_plus:
		AchievementManager.unlock(AchievementManager.A.WIN_NG)
	if GameManager.day <= 100:
		AchievementManager.unlock(AchievementManager.A.SPEEDRUN)
	
	Settings.set_setting(Settings.SettingType.UNLOCKED_NG, true)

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
			var i = .4
			var t = create_tween()
			for s in sprites_to_show:
				t.tween_interval(i)
			
			t.step_finished.connect(func (idx): pop_sprite(sprites_to_show[idx]))
	)
	
	var x = create_tween()
	x.tween_interval(8.)
	x.tween_property(windah, "modulate", Color.WHITE, 6)
	x.finished.connect(zoom_out)

func zoom_out() -> void:
	var p = create_tween()
	p.tween_property(bg_elements, "position", Vector2(-388, -121), 3)
	
	var s = create_tween()
	s.tween_property(bg_elements, "scale", Vector2.ONE * 2.5, 3)
	s.finished.connect(play_credits)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("hit") && credit_scroll.is_playing():
		var x = create_tween()
		x.tween_property(credit_scroll, "speed_scale", 3., 0.5)

func play_credits() -> void:
	GameManager.state = Enums.State.HOME
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	
	if GameManager.new_game_plus:
		found.hide()
		credit_scroll.play("scroll")
		credit_scroll.animation_finished.connect(
			func (_a):
					var r = create_tween()
					r.tween_property(rocket_logo, "modulate", Color.WHITE, 3)
					r.tween_property(thanks, "modulate", Color.WHITE, 1.)
					r.tween_property(button, "modulate", Color.WHITE, 1.)
					r.finished.connect(func (): button.disabled = false)
		)
		return
	
	var m = create_tween()
	m.tween_property(rocket_logo, "modulate", Color.WHITE, 3)
	
	var x = create_tween()
	x.tween_interval(3.)
	stuff.map(func (b): b.show())
	x.tween_property(found, "modulate", Color.WHITE, 1.)
	x.tween_property(stuff[0], "modulate", Color.WHITE, 1.)
	x.tween_property(stuff[1], "modulate", Color.WHITE, 1.)
	x.tween_property(stuff[2], "modulate", Color.WHITE, 1.)
	x.tween_property(button, "modulate", Color.WHITE, 1.)
	x.finished.connect(func (): button.disabled = false)

func pop_sprite(s: Sprite2D) -> void:
	if s.modulate != Color.TRANSPARENT:
		return
	
	var m = create_tween()
	m.tween_property(s, "modulate", Color.WHITE, 1.)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.BUTTON_DOWN)
	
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
