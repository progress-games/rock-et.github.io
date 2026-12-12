extends Resource
class_name ActiveDrink

enum EnhancementType {
	DOUBLE_SHOT,
	TALL_ORDER,
	LETHAL,
	MICRODOSE,
	BINGE,
	ZERO_PERCENT,
	NONE
}

@export var drink_name: String
@export var drink_modifiers: Array[DrinkModifier]
@export var enhancement: EnhancementType

@export var tall_order_days_left := 1
