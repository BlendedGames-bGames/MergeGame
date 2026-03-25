extends ItemModifier
class_name ItemEvolver

@export var levels_up: int = 1

func apply_to(item: ItemBase):
	var new_nivel = item.nivel + levels_up
	var result = Systemfusion.get_fusion_result(item.tipo, new_nivel)

	if result == null:
		return [item]
	else:
		return [result]
