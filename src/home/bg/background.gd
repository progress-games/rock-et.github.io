extends Node2D

const BLIZZARD_AUDIO := preload("uid://gci72p7bd82e")

@export var state_positions: Dictionary[Enums.State, Vector2] = {}
@export var planet_positions: Dictionary[Enums.Planet, Vector2] = {}
@export var transition_positions: Dictionary[Enums.Planet, Vector2] = {}
@onready var smoke: GPUParticles2D = $Vulcan/VulcanFull/Smoke
@onready var bunker: TextureButton = $Vulcan/StateButtons/Bunker

@onready var eruption: Node2D = $Vulcan/VulcanFull/Eruption
@onready var ash: CPUParticles2D = $Vulcan/VulcanFull/Eruption/Ash
@onready var clouds: CPUParticles2D = $Vulcan/VulcanFull/Eruption/Clouds
@onready var clouds_2: CPUParticles2D = $Vulcan/VulcanFull/Eruption/Clouds2
@onready var home: Node2D = $".."


var target: Vector2
const TRANSITION_SPEED := 40
const SPEED := 3
const PLANET_BUFFER := 30
const endless_bg := preload("uid://dt501pcvxbn2d")

var transitioning: bool = false
var blizzard_audio: AudioStreamPlayer

"""
so it should hit a point then go into a cutscene.
asteroids stop spawning, mouse goes to hold mode, rocket comes into vision

needs to be done (then this feature is done):
	smooth transition
	pull rocket into view 
"""

func _ready() -> void:
	GameManager.boost.connect(func (amount):
		target.y += GameManager.DISTANCES[GameManager.planet] * amount
	)
	
	GameManager.state_changed.connect(
		func (s):
			if s == Enums.State.MISSION:
				target = planet_positions[GameManager.planet] + state_positions[s]
				if eruption.visible || GameManager.eruption_progress == 0.:
					end_eruption()
			elif s == Enums.State.HOME:
				target = planet_positions[GameManager.planet] + state_positions[s]
				if GameManager.planet == Enums.Planet.VULCAN:
					smoke.amount_ratio = lerp(.05, .2, GameManager.eruption_progress)
	)
	
	GameManager.planet_changed.connect(
		func (p: Enums.Planet):
			if p != Enums.Planet.END:
				target = planet_positions[p]
	)
	
	GameManager.erupted.connect(start_eruption)

func start_eruption() -> void:
	var t = Timer.new()
	t.timeout.connect(
		func ():
			eruption.show()
			smoke.emitting = false
			ash.emitting = true
			clouds.emitting = true
			clouds_2.emitting = true
			
			if !GameManager.player.has_discovered_state(Enums.State.BUNKER):
				home._reveal_state(
					home.managed_states[
						home.managed_states.find_custom(func (x): return x.state == Enums.State.BUNKER)
					]
				)
			
			bunker.show()
			t.queue_free()
			AudioManager.create_audio.call_deferred(SoundEffect.SOUND_EFFECT_TYPE.ERUPTION)
	)
	add_child(t)
	t.start(5)
	
	AudioManager.create_audio.call_deferred(SoundEffect.SOUND_EFFECT_TYPE.RUMBLE)
	
	var s = create_tween()
	s.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	s.tween_property(smoke, "amount_ratio", 1., 10)

func end_eruption() -> void:
	ash.emitting = false
	clouds.emitting = false
	clouds_2.emitting = false
	
	var m = create_tween()
	m.tween_property(eruption, "modulate", Color.TRANSPARENT, 10)
	m.finished.connect(func (): 
		eruption.hide()
		smoke.emitting = true
		bunker.hide()
		eruption.modulate = Color.WHITE)

func _process(delta: float) -> void:
	if GameManager.state == Enums.State.MISSION and not transitioning:
		target.y += StatManager.get_stat("thruster_speed").value * delta + \
			(GameManager.current_click_boost) * delta
	elif transitioning:
		target.y += delta * TRANSITION_SPEED
	
	position += (target - position) * delta * SPEED
	
	if !GameManager.endless && GameManager.state == Enums.State.MISSION:
		check_for_transition()
	elif GameManager.endless:
		$Kruos.visible = false

func check_for_transition() -> void:
	if GameManager.planet == Enums.Planet.END:
		return
	
	var next_planet = GameManager.planet + 1
	var pos = transition_positions[GameManager.planet + 1]
	if position.y > pos.y && !transitioning:
		transitioning = true
		if next_planet == Enums.Planet.END:
			end_game()
			return
		GameManager.music_changed.emit(next_planet)
	elif transitioning && position.y > planet_positions.get(GameManager.planet + 1, Vector2(0, 999999999)).y:
		transitioning = false
		GameManager.planet_changed.emit(next_planet)
		GameManager.state_changed.emit(Enums.State.HOME)
		GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)

func end_game() -> void:
	GameManager.game_ended.emit()
	GameManager.music_changed.emit(Enums.Planet.END)
