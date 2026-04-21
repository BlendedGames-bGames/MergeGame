extends Node
class_name Dialogue

signal nodo_cambiado(nodo_actual)
signal dialogo_terminado

var nodos: Array = []
var index_actual: int = 0
var activo: bool = false
var background_inicial: String = ""
var background_final: String = ""

func iniciar(data: Dictionary, start_index: int = 0) -> void:
	if !data.has("generated_dialogue"):
		push_error("No existe generated_dialogue")
		return
	
	var gd = data["generated_dialogue"]
	
	if !gd.has("nodes"):
		push_error("No existe nodes dentro de generated_dialogue")
		return
	
	nodos = gd["nodes"]
	index_actual = clamp(start_index, 0, nodos.size() - 1)
	activo = true
	
	background_inicial = gd.get("initial_background", "")
	background_final = gd.get("final_background", "")
	
	_emitir_nodo_actual()

func avanzar():
	if !activo:
		return
	
	index_actual += 1
	
	if index_actual >= nodos.size():
		activo = false
		emit_signal("dialogo_terminado")
		return
	
	_emitir_nodo_actual()
	

func _emitir_nodo_actual():
	var nodo = nodos[index_actual]
	var world = Managergrids.world_config
	
	world.current_dialogue_index = index_actual
	emit_signal("nodo_cambiado", nodo)
