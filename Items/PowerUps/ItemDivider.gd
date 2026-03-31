@tool
extends ItemModifier
class_name ItemDivider

@export var pieces: int = 3

func apply_to(item: ItemBase):
	
	# Si esta bloqueado, es generador o tiene nivel 1 (el más bajo) no se puede dividir
	if item.get_item_bloqueado() or item.is_item_generator() or item.get_item_nivel() == 1:
		return []
		
	var lower_item = Systemfusion.get_lower_level(item)
	
	var results = []
	for i in range(pieces):
		results.append(lower_item)

	return results
