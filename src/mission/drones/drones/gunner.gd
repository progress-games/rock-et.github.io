extends Drone

func shoot() -> void:
	consume_ammo()
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.GUNNER)
	
	shot.emit(create_bullet())
	
