extends Control

@onready var window: OptionButton = $VBoxContainer/OptionButton

@onready var size_slider: HSlider = $VBoxContainer/HBoxContainer/HSlider
@onready var size_label: Label = $VBoxContainer/HBoxContainer/Label2

func _ready() -> void:
	window.item_selected.connect(func (i: int):
		if i == 0: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	)
	
	window.select(0)
	
	size_slider.value_changed.connect(
		func (v: float):
			Settings.set_setting(Settings.SettingType.ERUPTION_SIZE, v)
			AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.SLIDER)
			size_label.text = str(v) + "x"
	)
	
	Settings.setting_updated.connect(func (s, v): 
		match s:
			Settings.SettingType.ERUPTION_SIZE: 
				size_slider.set_value_no_signal(v)
				size_label.text = str(v) + "x"
	)
	
