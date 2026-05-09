extends ItemModifier
class_name ItemEvolver

@export var levels_up: int = 1

func apply_to(item: ItemBase):
	
	# Si esta bloqueado, es generador no se puede dividir
	if item.get_item_bloqueado() or item.is_item_generator() or item is LimitedGenerator:
		return []
	
	var new_nivel = item.nivel + levels_up
	var result = Systemfusion.get_item_by_type_level(item.get_item_tipo(), new_nivel)

	if result == null: # como el nivel máximo no lo puedo saber con certeza, será si lo encuentra
		return []
	else:
		return [result]
