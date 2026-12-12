extends Resource
class_name DrinkModifier

enum ModifierType {
	POSITIVE,
	NEGATIVE
}

"""
asteroid spawn rate
mineral value
hit strength
hit size
clicks
gold drop chance
lightning chance
initial boost
erratic asteroids
initial autoclick
"""

enum ModifyingStat {
	ASTEROIDS,
	MINERAL_VALUE,
	HIT_STRENGTH,
	HIT_SIZE,
	CLICKS,
	DIAMOND_CHANCE,
	LIGHTNING_CHANCE,
	INITIAL_BOOST,
	ERRATIC_ASTEROIDS,
	INITIAL_AUTOCLICK,
	COIN_CHANCE
}

const DESCRIPTIONS := {
	ModifyingStat.ASTEROIDS: "asteroid spawn rate",
	ModifyingStat.MINERAL_VALUE: "all mineral value",
	ModifyingStat.HIT_STRENGTH: "hit strength",
	ModifyingStat.HIT_SIZE: "hit size",
	ModifyingStat.CLICKS: "clicks",
	ModifyingStat.DIAMOND_CHANCE: "diamond drop chance",
	ModifyingStat.LIGHTNING_CHANCE: "lightning chance",
	ModifyingStat.INITIAL_BOOST: "initial boost",
	ModifyingStat.ERRATIC_ASTEROIDS: "erratic asteroids",
	ModifyingStat.INITIAL_AUTOCLICK: "initial autoclick",
	ModifyingStat.COIN_CHANCE: "coin drop chance"
}

@export var modifier_type: ModifierType
@export var modifying_stat: ModifyingStat
@export var amount: float

func get_img(s: String) -> String:
	var t = DESCRIPTIONS[modifying_stat]
	return "[hint='" + t + "']" + s + " [img " + "tooltip='" + t +\
		  "']"\
		+ "res://bar/bar/symbols/" + \
		ModifyingStat.find_key(modifying_stat).to_lower() + ".png" + "[/img]"

func get_amount(enhancement: ActiveDrink.EnhancementType) -> float:
	var m = snappedf(amount, .01)
	
	match enhancement:
		ActiveDrink.EnhancementType.DOUBLE_SHOT:
			if modifier_type == ModifierType.POSITIVE:
				match modifying_stat:
					ModifyingStat.ASTEROIDS: m += .25
					ModifyingStat.MINERAL_VALUE: m += .75
					ModifyingStat.HIT_STRENGTH: m += .2
					ModifyingStat.HIT_SIZE: m += .25
					ModifyingStat.CLICKS: m += 4
					ModifyingStat.DIAMOND_CHANCE: m += .05
					ModifyingStat.COIN_CHANCE: m += .04
					ModifyingStat.LIGHTNING_CHANCE: m += .2
					ModifyingStat.INITIAL_BOOST: m += 30.
					ModifyingStat.INITIAL_AUTOCLICK: m += 3.
		ActiveDrink.EnhancementType.LETHAL:
			m *= 4.
		ActiveDrink.EnhancementType.MICRODOSE:
			if modifier_type == ModifierType.POSITIVE:
				match modifying_stat:
					ModifyingStat.ASTEROIDS: m = 1.05
					ModifyingStat.MINERAL_VALUE: m = 1.05
					ModifyingStat.HIT_STRENGTH: m = 1.07
					ModifyingStat.HIT_SIZE: m = 1.05
					ModifyingStat.CLICKS: m = 1
					ModifyingStat.DIAMOND_CHANCE: m = .01
					ModifyingStat.COIN_CHANCE: m = .01
					ModifyingStat.LIGHTNING_CHANCE: m = .04
					ModifyingStat.INITIAL_BOOST: m = 10.
					ModifyingStat.INITIAL_AUTOCLICK: m = 1.
			else:
				match modifying_stat:
					ModifyingStat.MINERAL_VALUE: m = .98
					ModifyingStat.HIT_STRENGTH: m = .98
					ModifyingStat.HIT_SIZE: m = .97
					ModifyingStat.CLICKS: m = 0
					ModifyingStat.ERRATIC_ASTEROIDS: m = 1.05
		ActiveDrink.EnhancementType.ZERO_PERCENT:
			if modifier_type == ModifierType.NEGATIVE:
				match modifying_stat:
					ModifyingStat.MINERAL_VALUE: m = 1.
					ModifyingStat.HIT_STRENGTH: m = 1.
					ModifyingStat.HIT_SIZE: m = 1.
					ModifyingStat.CLICKS: m = 0
					ModifyingStat.ERRATIC_ASTEROIDS: m = 1.
		ActiveDrink.EnhancementType.BINGE:
			if modifier_type == ModifierType.NEGATIVE:
				match modifying_stat:
					ModifyingStat.MINERAL_VALUE: m -= .25
					ModifyingStat.HIT_STRENGTH: m -= .15
					ModifyingStat.HIT_SIZE: m -= .1
					ModifyingStat.CLICKS: m -= 1
					ModifyingStat.ERRATIC_ASTEROIDS: m += .5
	
	return m

func get_text(enhancement: ActiveDrink.EnhancementType) -> String:
	var m = get_amount(enhancement)
	
	match modifying_stat:
		ModifyingStat.ASTEROIDS:
			m = int((m - 1) * 100)
			return get_img(("+" if modifier_type == ModifierType.POSITIVE else "") + str(m) + "%")
		ModifyingStat.MINERAL_VALUE:
			m = int((m - 1) * 100)
			return get_img(("+" if modifier_type == ModifierType.POSITIVE else "") + str(m) + "%")
		ModifyingStat.HIT_STRENGTH:
			m = int((m - 1) * 100)
			return get_img(("+" if modifier_type == ModifierType.POSITIVE else "") + str(m) + "%")
		ModifyingStat.HIT_SIZE:
			m = int((m - 1) * 100)
			return get_img(("+" if modifier_type == ModifierType.POSITIVE else "") + str(m) + "%")
		ModifyingStat.CLICKS:
			return get_img(("+" if m > 0 else "") + str(int(m)))
		ModifyingStat.DIAMOND_CHANCE:
			return get_img("+" + str(int(ceil(m * 100))) + "%")
		ModifyingStat.COIN_CHANCE:
			return get_img("+" + str(int(ceil(m * 100))) + "%")
		ModifyingStat.LIGHTNING_CHANCE:
			return get_img("+" + str(int(ceil(m * 100))) + "%")
		ModifyingStat.INITIAL_BOOST:
			return get_img("+" + str(m) + "px")
		ModifyingStat.ERRATIC_ASTEROIDS:
			if m <= 1.5:
				return get_img("0.1x")
			if m <= 2:
				return get_img("1x")
			elif m <= 3:
				return get_img("2x")
			elif m <= 4:
				return get_img("4x")
			else:
				return get_img("10x")
		ModifyingStat.INITIAL_AUTOCLICK:
			return get_img("+" + str(m) + "s")
	
	return "lol what"
