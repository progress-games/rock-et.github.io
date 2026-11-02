extends Node2D

const LAVA := 1000
const SNOW := 200
const CLOUDS := 48
const SMOKE := 1000

@onready var lava_left: GPUParticles2D = $LavaLeft
@onready var lava_right: GPUParticles2D = $LavaRight
@onready var snow: CPUParticles2D = $Ash
@onready var clouds: CPUParticles2D = $Clouds
@onready var smoke: GPUParticles2D = $"../Smoke"
@onready var clouds_2: CPUParticles2D = $Clouds2

func _ready() -> void:
	Settings.setting_updated.connect(
		func (s, v):
			if s != Settings.SettingType.ERUPTION_SIZE:
				return
			
			if v <= 0.:
				hide()
				return
			
			lava_left.amount = LAVA * v
			lava_right.amount = LAVA * v
			snow.amount = SNOW * v
			clouds.amount = CLOUDS * v
			smoke.amount = SMOKE * v
			clouds_2.amount = CLOUDS * v
	)
