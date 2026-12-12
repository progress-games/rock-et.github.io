extends Control

@onready var text_lines: Array[Label] = [
	$Label, $Label2, $Label3, $Label4, $Label5, $Label8, $Label6, $Label7
]

@onready var speech_bubble_merge: SpeechBubble = $"../SpeechBubbleMerge"
@onready var next: Button = $"../Next"
@onready var reset: Button = $"../Reset"

@onready var drones: NinePatchRect = $"../Upgrading/Drones/Drones"
@onready var drone_grid: DroneGrid = $"../Upgrading/Drones/Drones/DroneGrid"

@onready var merging: TextureRect = $"../Upgrading/Drones/Merging"
@onready var upgrading: Control = $"../Upgrading"
@onready var stats: VBoxContainer = $"../Upgrading/Drones/Stats"

@onready var start: TextureButton = $"../Upgrading/StartUpgrade/Start"

var text_tween: Tween

var top_drone: DraggingDrone

var current_idx: int = -1

func _ready() -> void:
	if GameManager.tutorial_progress.has(Enums.Tutorial.MERGING):
		queue_free()
		return
	
	speech_bubble_merge.tree_exited.connect(
		func ():
			var t = Timer.new()
			t.timeout.connect(start_tutorial)
			t.autostart = true
			t.wait_time = 1.
			t.one_shot = true
			add_child(t)
	)
	next.pressed.connect(next_line)
	reset.pressed.connect(func (): current_idx = -1; start_tutorial())
	hide()

func start_tutorial() -> void:
	show()
	next.hide()
	reset.show()
	next_line()

func tween_text(label: Label, show_next: bool = false) -> void:
	var text = label.text
	label.text = ""
	label.show()
	if text_tween: text_tween.finished.emit(); text_tween.kill()
	next.hide()
	text_tween = create_tween()
	text_tween.tween_property(label, "text", text, 0.015 * text.length())
	AudioManager.start_text()
	text_tween.finished.connect(AudioManager.stop_text)
	
	if show_next:
		text_tween.finished.connect(next.show)

func next_line() -> void:
	current_idx += 1
	
	GameManager.read_tutorial(Enums.Tutorial.MERGING)
	
	if current_idx >= text_lines.size():
		queue_free()
		next.hide()
		reset.hide()
		return
	
	text_lines[current_idx - 1].hide()
	
	match current_idx:
		0:
			tween_text(text_lines[current_idx], false)
			drones.z_index = 5
			upgrading.drag_started.connect(func (d): 
				d.z_index = 6
				top_drone = d
				next_line()
			, CONNECT_ONE_SHOT)
		1:
			drones.z_index = 0
			merging.z_index = 5
			tween_text(text_lines[current_idx], false)
			upgrading.drone_dropped.connect(
				func (d):
					d.z_index = 0
					next_line()
			, CONNECT_ONE_SHOT)
		2:
			tween_text(text_lines[current_idx], false)
			drones.z_index = 5
			merging.z_index = 0
			upgrading.drag_started.connect(func (d): 
				d.z_index = 6
				next_line()
			, CONNECT_ONE_SHOT)
		3:
			drones.z_index = 0
			merging.z_index = 5
			tween_text(text_lines[current_idx], false)
			upgrading.drone_dropped.connect(
				func (d):
					d.z_index = 0
					next_line()
			, CONNECT_ONE_SHOT)
		4:
			merging.z_index = 0
			stats.z_index = 5
			tween_text(text_lines[current_idx], true)
		5:
			top_drone.z_index = 5
			stats.z_index = 0
			tween_text(text_lines[current_idx], true)
		6:
			top_drone.z_index = 0
			start.z_index = 5
			tween_text(text_lines[current_idx])
			start.pressed.connect(next_line, CONNECT_ONE_SHOT)
		7:
			start.z_index = 0
			tween_text(text_lines[current_idx], true)
			next.text = "done!"
