extends Control

const MULTIHIT_RANGE = 27
const GREEN := Color("239063")
const RED := Color(0.682, 0.137, 0.204, 1.0)
const FULL := Vector2(13, 6) # size.y, position.y
const EMPTY := Vector2(4, 15)

const TEXT_SPEED := 0.02

@onready var asteroids: Node2D = $"../AsteroidSpawner/Asteroids"
@onready var mineral_spawner: MineralSpawner = $"../MineralSpawner"
@onready var asteroid_spawner: Node2D = $"../AsteroidSpawner"

@onready var hit_asteroid: Label = $Labels/HitAsteroid
@onready var multi_hit: Label = $Labels/MultiHit
@onready var asteroid_ring: Label = $Labels/AsteroidRing
@onready var asteroid_ring_arrow: TextureRect = $Labels/AsteroidRing/AsteroidRing

@onready var big_asteroid: Label = $Labels/BigAsteroid
@onready var orange_hitbar: Label = $Labels/OrangeHitbar

@onready var kruos_labels: Array[Label] = [
	$Labels/Welcome, 
	$Labels/Limited, 
	$Labels/Hitbar, 
	$Labels/Hitbar2, 
	$Labels/Hitbar3
]
@onready var next: Button = $Labels/Next
@onready var clicks_left: HBoxContainer = $"../UI/ClicksLeft"
@onready var mouse_pointer: ColorRect = $Labels/MousePointer
@onready var progress: ColorRect = $Labels/MousePointer/ColorRect/Progress
@onready var clicks_left_arrow: TextureRect = $Labels/ClicksLeft

@onready var corundum_label: Label = $Labels/Corundum

@onready var thruster_labels: Array[Label] = [
	$Labels/Thruster2,
	$Labels/Thruster3
]

@onready var vulcan_labels: Array[Label] = [
	$Labels/Vulcan, 
	$Labels/Vulcan2, 
	$Labels/Vulcan3
]

var vulcan_progress := -1
var kruos_progress := -1
var thruster_progress := -1

var looking_for_multi := false
var update_hitbar_text := false
var triggered_big_rock := false
var triggered_corundum := false

var focused: Asteroid

var text_tween: Tween

func _ready() -> void:
	hide()
	var waiting_for_love = false
	
	if on_planet(Enums.Planet.DYRT):
		if !has_done(Enums.Tutorial.FIRST_MISSION):
			after(1.15, first)
			waiting_for_love = true
		if !has_done(Enums.Tutorial.BIG_ROCK):
			wait_for_orange()
			waiting_for_love = true
		if !has_done(Enums.Tutorial.THRUSTER_SPEED) and StatManager.get_stat("thruster_speed").level > 1:
			after(1.5, thruster)
			waiting_for_love = true
		if !has_done(Enums.Tutorial.CORUNDUM):
			waiting_for_love = true
			wait_for_corundum()
	
	if on_planet(Enums.Planet.KRUOS):
		if !has_done(Enums.Tutorial.KRUOS_CLICKS):
			after(1.15, kruos)
			waiting_for_love = true
	
	if on_planet(Enums.Planet.VULCAN):
		if !has_done(Enums.Tutorial.VULCAN_DRONES):
			after(3., vulcan)
			waiting_for_love = true
	
	if !waiting_for_love:
		queue_free()

func on_planet(p: Enums.Planet) -> bool:
	return GameManager.planet == p

func has_done(t: Enums.Tutorial) -> bool:
	return GameManager.tutorial_progress.has(t)

func thruster() -> void:
	pause()
	next.hide()
	if thruster_progress > -1:
		hide_text(thruster_labels[thruster_progress])
	
	thruster_progress += 1
	
	if thruster_progress >= thruster_labels.size():
		GameManager.read_tutorial(Enums.Tutorial.THRUSTER_SPEED)
		play()
		queue_free()
		return
	
	var t = tween_text(thruster_labels[thruster_progress])
	t.finished.connect(
		func ():
			after(0.5, func (): next.show(); next.pressed.connect(thruster, CONNECT_ONE_SHOT))
	)

func kruos() -> void:
	pause()
	advance_kruos()
	next.pressed.connect(advance_kruos)

func advance_kruos() -> void:
	next.hide()
	kruos_progress += 1
	kruos_labels[max(0, kruos_progress - 1)].visible = false
	
	if kruos_progress == 2:
		clicks_left.z_index = 7
		clicks_left_arrow.show()
	else:
		clicks_left.z_index = 0
		clicks_left_arrow.hide()
	
	#if kruos_progress == 4:
		#mouse_pointer.visible = true
		#progress.color = GREEN
		#progress.size.y = FULL.x
		#progress.position.y = FULL.y
	#elif kruos_progress > 4:
		#progress.color = RED
		#progress.size.y = EMPTY.x
		#progress.position.y = EMPTY.y
	
	
	if kruos_progress == kruos_labels.size():
		GameManager.read_tutorial(Enums.Tutorial.KRUOS_CLICKS)
		get_children().map(func (x): x.release_focus())
		release_focus()
		play()
		queue_free()
		return
	
	var label = kruos_labels[kruos_progress]
	label.visible = true
	var t = tween_text(label)
	t.finished.connect(func (): after(0.3, next.show))

func vulcan() -> void:
	pause()
	advance_vulcan()
	GameManager.set_mouse_state.emit(Enums.MouseState.DEFAULT)
	next.pressed.connect(advance_vulcan)

func advance_vulcan() -> void:
	next.hide()
	vulcan_progress += 1
	vulcan_labels[max(0, vulcan_progress - 1)].visible = false
	
	
	if vulcan_progress == vulcan_labels.size():
		play()
		GameManager.read_tutorial(Enums.Tutorial.VULCAN_DRONES)
		queue_free()
		GameManager.set_mouse_state.emit(Enums.MouseState.MISSION)
		return
	
	var label = vulcan_labels[vulcan_progress]
	label.visible = true
	var t = tween_text(label)
	t.finished.connect(func (): after(0.3, next.show))

func wait_for_orange() -> void:
	if StatManager.get_stat("orange_portion").level == 1:
		return
	
	wait_for_big_rock()

func wait_for_corundum() -> void:
	asteroid_spawner.asteroid_spawned.connect(
		func (a: Asteroid):
			if a.asteroid_type == Enums.Asteroid.CORUNDUM && !triggered_corundum:
				triggered_corundum = true
				$"..".add_time(5.) # hmm
				after(1.15, func (): corundum(a)))

func corundum(a: Asteroid) -> void:
	if a == null: return
	pause()
	
	GameManager.read_tutorial(Enums.Tutorial.CORUNDUM)
	
	var t = tween_text(corundum_label)
	
	a.set_meta("asteroid", true)
	a.speed_mult = 0
	a.material.set_shader_parameter("width", 1)
	a.z_index = 6
	
	a.asteroid_broken.connect(
		func ():
			play()
			corundum_label.hide()
	)
	
	t.finished.connect(func (): 
		next.show(),
		CONNECT_ONE_SHOT)
	
	next.pressed.connect(
		func ():
			play()
			corundum_label.hide()
	, CONNECT_ONE_SHOT)

func wait_for_big_rock() -> void:
	asteroid_spawner.asteroid_spawned.connect(
		func (a: Asteroid):
			if a.level == 1 && !triggered_big_rock:
				triggered_big_rock = true
				$"..".add_time(2.) # hmm
				after(1.15, func (): fourth(a)))

func _process(_delta: float) -> void:
	if looking_for_multi: 
		look_for_multi()

func look_for_multi() -> void:
	for a in asteroids.get_children():
		for a2 in asteroids.get_children().filter(func (x): return x != a):
			for a3 in asteroids.get_children().filter(func (x): return x != a && x != a2):
				if in_multihit_range(a, a2, a3):
					third(a, a2, a3)
					looking_for_multi = false
					return

func in_multihit_range(a: Asteroid, a2: Asteroid, a3: Asteroid) -> bool:
	return a.position.distance_to(a2.position) < MULTIHIT_RANGE && \
		a2.position.distance_to(a3.position) < MULTIHIT_RANGE && \
		a3.position.distance_to(a.position) < MULTIHIT_RANGE

func after(secs: float, f: Callable) -> void:
	var t = Timer.new()
	t.wait_time = secs
	t.one_shot = true
	t.timeout.connect(func (): f.call(); t.queue_free())
	add_child(t)
	t.start()

func pause() -> void:
	asteroids.get_children().map(func (x: Node2D): x.remove_meta("asteroid"))
	GameManager.pause_locked = true
	get_tree().paused = true
	PhysicsServer2D.set_active(true)
	show()

func play() -> void:
	asteroids.get_children().map(func (x: Node2D): x.set_meta("asteroid", true))
	GameManager.pause_locked = false
	get_tree().paused = false
	hide()

func hide_text(label: Label) -> void:
	var t = create_tween()
	t.tween_property(label, "modulate:a", 0., .5)
	t.finished.connect(label.hide)

func tween_text(label: Label) -> Tween:
	label.show()
	var target = label.text
	label.text = ""
	
	if text_tween: text_tween.kill()
	
	text_tween = create_tween()
	text_tween.set_speed_scale(1.)
	text_tween.tween_property(label, "text", target, TEXT_SPEED * target.length())
	text_tween.finished.connect(AudioManager.stop_text)
	AudioManager.start_text()
	
	return text_tween

func first() -> void:
	if get_tree().paused:
		after(1.15, first)
		return
	pause()
	tween_text(hit_asteroid)
	
	focused = asteroids.get_child(0)
	focused.set_meta("asteroid", true)
	focused.speed_mult = 0
	focused.material.set_shader_parameter("width", 1)
	focused.material.set_shader_parameter("color", Color.WHITE)
	focused.z_index = 6
	
	GameManager.asteroid_hit.connect(func (_a, _h): 
		hide_text(hit_asteroid)
		var t = tween_text(asteroid_ring)
		t.finished.connect(
			func ():
				if !is_instance_valid(focused) or focused == null or focused.hits <= 0:
					second()
				else:
					GameManager.asteroid_broke.connect(second, CONNECT_ONE_SHOT),
		CONNECT_ONE_SHOT)
		asteroid_ring_arrow.global_position = focused.global_position - Vector2(35, 0),
		CONNECT_ONE_SHOT
	)

func _input(event: InputEvent) -> void:
	if !event.is_action_pressed("hit"):
		return
	
	if !text_tween:
		return
	
	text_tween.set_speed_scale(2.)

func second() -> void:
	hide_text(asteroid_ring)
	after(1, func(): 
		play()
		looking_for_multi = true)

func third(a: Asteroid, a2: Asteroid, a3: Asteroid) -> void:
	pause()
	tween_text(multi_hit)
	
	a.set_meta("asteroid", true)
	a.speed_mult = 0
	a.material.set_shader_parameter("width", 1)
	a.material.set_shader_parameter("color", Color.WHITE)
	a.z_index = 6
	
	a2.set_meta("asteroid", true)
	a2.speed_mult = 0
	a2.material.set_shader_parameter("width", 1)
	a2.material.set_shader_parameter("color", Color.WHITE)
	a2.z_index = 6
	
	a3.set_meta("asteroid", true)
	a3.speed_mult = 0
	a3.material.set_shader_parameter("width", 1)
	a3.material.set_shader_parameter("color", Color.WHITE)
	a3.z_index = 6
	
	GameManager.asteroid_broke.connect(func (): play(); multi_hit.hide(), CONNECT_ONE_SHOT)
	
	GameManager.read_tutorial(Enums.Tutorial.FIRST_MISSION)

func fourth(a: Asteroid) -> void:
	if a == null: return
	pause()
	
	tween_text(big_asteroid)
	
	a.set_meta("asteroid", true)
	a.speed_mult = 0
	a.material.set_shader_parameter("width", 1)
	a.z_index = 6
	
	after(1, func (): orange_hitbar.show())
	
	GameManager.asteroid_broke.connect(func (): 
		play()
		update_hitbar_text = false
		big_asteroid.hide()
		orange_hitbar.hide()
		GameManager.read_tutorial(Enums.Tutorial.BIG_ROCK),
		CONNECT_ONE_SHOT)
