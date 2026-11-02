extends Drone

func shoot() -> void:
	super.shoot()
	
	AudioManager.create_audio(SoundEffect.SOUND_EFFECT_TYPE.PRICKER)
	
	var bullets = min(drone_stats.get_stat(DroneEnums.StatType.BULLETS_PER_SHOT), current_ammo)
	
	for i in range(bullets):
		current_ammo -= 1
		var b = create_bullet()
		shot.emit(b)
		b.rotation += (i / bullets) * 2 * PI
