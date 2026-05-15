extends Node
class_name GridLogic

'''Método que determina el tipo de caso que aplica luego de terminado el arrastre'''
func resolve_drop(from_item, to_item, to_blocked: bool) -> Dictionary:

	if from_item == null:
		return {"type": "none"}

	# mover normal
	if to_item == null:
		return {"type": "move"}

	# intentar fusion SIEMPRE primero
	var result = Systemfusion.is_fusion(from_item, to_item)

	if result.size() > 0:
		return {
			"type": result["type"], # "fusion" o "power"
			"items": result["items"]
		}

	# si no hubo fusion, recién revisar bloqueo
	if to_blocked:
		return {"type": "blocked"}

	# intercambio normal
	return {"type": "swap"}
