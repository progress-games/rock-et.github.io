extends TextureButton

@export var offscreen_pos: Vector2
@export var final_pos: Vector2

@onready var houses: Control = $"../../../StateButtons/Alfheim/Houses"
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var waiting_to_fly := false

func _ready() -> void:
	hide()
	position = Vector2(20, 47)
	houses.all_on.connect(reveal, CONNECT_ONE_SHOT)
	
	GameManager.state_changed.connect(
		func (s):
			if s == Enums.State.HOME && waiting_to_fly:
				animation_player.stop()
				fly_away()
			
			if s == Enums.State.UFO && !GameManager.new_game_plus:
				waiting_to_fly = true
	)

func fly_away() -> void:
	waiting_to_fly = false
	var x = create_tween()
	x.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	x.tween_property(self, "position:x", offscreen_pos.x, 1.)
	
	var y = create_tween()
	y.tween_property(self, "position:y", offscreen_pos.y, 1.)
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UFO_FLY_IN)

func reveal() -> void:
	animation_player.stop()
	show()
	AchievementManager.unlock(AchievementManager.A.ALFHEIM_LIGHTS)
	
	rotation = 0
	position = Vector2(20, 47)
	
	var x = create_tween()
	x.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	x.tween_property(self, "position:x", offscreen_pos.x, 1.)
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UFO_FLY_IN)
	
	var y = create_tween()
	y.tween_property(self, "position:y", offscreen_pos.y, 1.)
	
	var r = create_tween()
	r.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	r.tween_interval(.2)
	r.tween_property(self, "rotation_degrees", 35., .4)
	r.tween_interval(1.5)
	r.tween_property(self, "rotation", 0, 2.)
	
	x.tween_property(self, "position", final_pos, 2.)
	x.finished.connect(func ():
		animation_player.play("floatin")
		AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UFO_FLY_BACK)
	)
