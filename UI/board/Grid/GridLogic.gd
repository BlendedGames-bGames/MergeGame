extends Node
class_name GridLogic

'''Método que determina el tipo de caso que aplica luego de terminado el arrastre'''
func resolve_drop(from_item, to_item, to_blocked_parcial: bool, to_blocked_completo: bool) -> Dictionary:
	if from_item == null:
		return {"type": "none"}
		
	if to_item == null:
		# mover normal solo si no está bloqueado parcial ni completo
		if to_blocked_completo or to_blocked_parcial:
			return {"type": "blocked"}
		return {"type": "move"}
		
	# intentar fusionar primero
	var result = Systemfusion.is_fusion(from_item, to_item)
	if result.size() > 0:
		# fusión permitida incluso si hay bloqueo parcial
		if to_blocked_completo:
			return {"type": "blocked"}
		return {
			"type": result["type"],
			"items": result["items"]
		}
		
	# si no hubo fusión
	if to_blocked_completo:
		return {"type": "blocked"}
	if to_blocked_parcial:
		return {"type": "blocked"} # no permitimos swap en parcial
		
	# intercambio normal
	return {"type": "swap"}
