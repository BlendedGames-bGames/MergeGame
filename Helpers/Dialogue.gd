extends Node
class_name Dialogue

signal nodo_cambiado(nodo_actual)
signal dialogo_terminado

var nodos: Array = []
var index_actual: int = 0
var activo: bool = false
var background_inicial: String = ""
var background_final: String = ""

func iniciar(data: Dictionary) -> void:
	if !data.has("nodos"):
		push_error("El JSON no contiene nodos")
		return
	
	nodos = data["nodos"]
	index_actual = 0
	activo = true
	
	# Guardar backgrounds desde el nivel raíz
	background_inicial = data.get("background_inicial", "")
	background_final = data.get("background_final", "")
	
	_emitir_nodo_actual()

func avanzar() -> void:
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
	emit_signal("nodo_cambiado", nodo)

func get_nodo_actual() -> Dictionary:
	if index_actual < nodos.size():
		return nodos[index_actual]
	return {}
