extends Node
class_name GridLogic

'''Método que determina el tipo de caso que aplica luego de terminado el arrastre'''
func resolve_drop(from_item, to_item, to_blocked: bool) -> Dictionary:

	if from_item == null:
		return {"type": "none"}

	if to_item == null:
		return {"type": "move"}

	if to_blocked:
		return {"type": "blocked"}

	var result = Systemfusion.is_fusion(from_item, to_item)

	if result.size() > 0:
		
		return {
			"type": result["type"], # "fusion" o "power"
			"items": result["items"]
		}

	return {"type": "swap"}
