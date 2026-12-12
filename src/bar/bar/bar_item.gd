extends Resource
class_name BarItem

enum DisplayType {
	CHANCE,
	BASIC,
	FLOAT
}

@export var item_name: String
@export var item_description: String
@export var texture: Texture2D
@export var max_quantity: int = 9999
@export var value: float
@export var display_type: DisplayType
@export var price: float
@export var scale: float = 1.

func get_description(quantity: int = 1) -> String:
	var v: String
	if display_type == DisplayType.CHANCE:
		v = str(int(snappedf(get_value(quantity) * 100, 1)))
	elif display_type == DisplayType.BASIC:
		v = str(int(snappedf(get_value(quantity), 1)))
	else:
		v = str(snappedf(get_value(quantity) + 1., .1))
	
	return item_description.replace("VALUE", v)

func get_value(quantity: int) -> float:
	return value * quantity
