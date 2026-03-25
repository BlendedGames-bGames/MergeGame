extends ItemModifier
class_name ItemDivider

@export var pieces: int = 3

func apply_to(item: ItemBase):
	if item.nivel <= 0:
		return [nivel]  # no se puede dividir

	var lower_item = Systemfusion.get_lower_level(item)

	var results = []
	for i in range(pieces):
		results.append(lower_item)

	return results
