extends Node
class_name ApiClient

# Señales
signal json_recibido(data)

var http_request: HTTPRequest

func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(self._on_request_completed)
	
# Función pública para pedir un JSON por nombre de archivo
func get_json(nombre_archivo: String) -> void:
	var url = "http://localhost:8000/dialogue/%s" % nombre_archivo
	var error = http_request.request(url)
	if error != OK:
		push_error("Error al hacer la petición: %s" % error)
		
# Callback cuando la petición termina
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var text = body.get_string_from_utf8()
		var json_result = JSON.parse_string(text)
		if json_result:
			# Emitir una señal para notificar a otros nodos
			emit_signal("json_recibido", json_result)
		else:
			push_error("Error parseando JSON")
	else:
		push_error("Error en la respuesta: %s" % response_code)
