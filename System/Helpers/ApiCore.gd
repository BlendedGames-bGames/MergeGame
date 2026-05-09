extends Node
class_name ApiCore

var http_request: HTTPRequest

signal whoami_success(data: Dictionary)
signal whoami_failed(error: String)
signal points_success(data: Array)
signal points_failed(error: String)

func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)

func whoami(token: String) -> void:
	var url = "https://lsg.diinf.usach.cl/lsg-auth/whoami"
	var headers = [
		"Authorization: Bearer %s" % token
	]
	var err = http_request.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("whoami_failed", "Error al enviar request: %s" % err)

# Paso 2: obtener puntos
func get_points(token: String, id_players: int) -> void:
	var url = "https://lsg.diinf.usach.cl/lsg-core-api/players/%s/attributes/points" % id_players
	var headers = ["Authorization: Bearer %s" % token]
	var err = http_request.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("points_failed", "Error al enviar request: %s" % err)

# Manejo de respuestas
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY and data.has("id_players"):
			print("whoami success")
			emit_signal("whoami_success", data)
		elif typeof(data) == TYPE_ARRAY:
			print("point sucess")
			emit_signal("points_success", data)
		else:
			emit_signal("whoami_failed", "Respuesta inesperada")
	else:
		# Si el backend devuelve {"detail":"Token inválido o expirado."}
		var msg = body.get_string_from_utf8()
		emit_signal("whoami_failed", msg)
