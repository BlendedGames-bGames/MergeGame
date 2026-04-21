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
func get_json(id_escena: String) -> void:
	var url = config.dialogueBaseUrl % id_escena
	print("URL: ", url)
	var error = http_request.request(url)
	if error != OK:
		push_error("Error al hacer la petición: %s" % error)
		
# Callback cuando la petición http termina
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200: # si fue correcto lleva el json
		var text = body.get_string_from_utf8()
		var json = JSON.new()
		var error = json.parse(text)
		print("Se termina")
		if error == OK:
			var data = json.data
			print("DATA", data)
			emit_signal("json_recibido", data)
		else:
			push_error("Error parseando JSON")
	else:
		push_error("Error en la respuesta: %s" % response_code)
