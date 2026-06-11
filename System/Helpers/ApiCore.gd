extends Node
class_name ApiCore

signal whoami_success(data: Dictionary)
signal whoami_failed(error: String)
signal points_success(data: Array)
signal points_failed(error: String)
signal preview_success(data: Array)
signal preview_failed(error: String)
signal redeem_success(data: Array)
signal redeem_failed(error: String)


signal session_success(data: Array) # start
signal session_end(data: Array) # end
signal session_failed(error: String) # failed start

var req_whoami := HTTPRequest.new()
var req_point := HTTPRequest.new()
var req_preview := HTTPRequest.new()
var req_redeem := HTTPRequest.new()
var req_session := HTTPRequest.new()

# Función auxiliar para crear un HTTPRequest independiente
func _ready():
	add_child(req_whoami)
	add_child(req_point)
	add_child(req_preview)
	add_child(req_redeem)
	req_whoami.request_completed.connect(_on_whoami_completed)
	req_point.request_completed.connect(_on_points_completed)
	req_preview.request_completed.connect(_on_preview_completed)
	req_redeem.request_completed.connect(_on_redeem_completed)
	req_session.request_completed.connect(_on_session_completed)

# Método para usar whoami
func whoami(token: String) -> void:
	var url = config.rute_auth + "/whoami"
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_whoami.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("whoami_failed", "Error al enviar request: %s" % err)

# Método para traer los puntos de todas las dimensiones
func get_points(token: String, id_players: int) -> void:
	var url = config.rute_core + "/players/%s/attributes/points" % id_players
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_point.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("points_failed", "Error al enviar request: %s" % err)
		
func preview(token: String, id_players: int, item_data: Dictionary) -> void:
	var url = config.rute_core + "/videogames/%s/players/%s/redeem/preview" % [config.ID_GAME, id_players]
	print("URL:", url)
	print("BODY:", item_data)
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify(item_data)
	var err = req_preview.request(url, headers, HTTPClient.METHOD_POST, body)
	print("ERR REQUEST:", err)
	if err != OK:
		emit_signal("redeem/_failed", "Error al enviar request: %s" % err)

func redeem(token: String, id_players: int, item_data: Dictionary) -> void:
	var url = config.rute_core + "/videogames/%s/players/%s/redeem" % [config.ID_GAME, id_players]
	print("URL:", url)
	print("BODY:", item_data)
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify(item_data)
	var err = req_redeem.request(url, headers, HTTPClient.METHOD_POST, body)
	print("ERR REQUEST:", err)
	if err != OK:
		emit_signal("redeem_failed", "Error al enviar request: %s" % err)

func start_session(token: String, id_players: int):
	var url = config.rute_core + "/videogames/%s/players/%s/sessions" % [config.ID_GAME, id_players]
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_session.request(url, headers, HTTPClient.METHOD_POST)
	if err != OK:
		emit_signal("session_failed", "Error al iniciar session: %s" % err)
	
func end_session(token: String, id_players: int, session_id: int) -> void:
	var url = config.rute_core + "/videogames/%s/players/%s/sessions/%s/end" % [config.ID_GAME, id_players, session_id]
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_session.request(url, headers, HTTPClient.METHOD_PATCH)
	if err != OK:
		emit_signal("session_failed", "Error al terminar sesión: %s" % err)

	
# Método que recibe resultado de whoami
func _on_whoami_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY and data.has("id_players"):
			print("whoami success")
			emit_signal("whoami_success", data)
		else:
			emit_signal("whoami_failed", "Respuesta inesperada")
	else:
		var msg = body.get_string_from_utf8()
		emit_signal("whoami_failed", msg)

# Método que recibe los atributos del jugador
func _on_points_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_ARRAY:
			print("points success")
			emit_signal("points_success", data)
		else:
			emit_signal("points_failed", "Respuesta inesperada")
	else:
		var msg = body.get_string_from_utf8()
		emit_signal("points_failed", msg)

func _on_preview_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	print("RESPONSE CODE:", response_code)
	print("BODY RAW:", body.get_string_from_utf8())
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY:
			emit_signal("preview_success", data)
		else:
			emit_signal("preview_failed", "Respuesta inesperada")
	else:
		var msg = body.get_string_from_utf8()
		emit_signal("preview_failed", msg)

func _on_redeem_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var raw_body := body.get_string_from_utf8()
	var data = JSON.parse_string(raw_body)
	if response_code == 200:
		# Éxito: status = redeemed
		if typeof(data) == TYPE_DICTIONARY and data.has("status") and data["status"] == "redeemed":
			emit_signal("redeem_success", data)
		else:
			emit_signal("redeem_failed", "Respuesta inesperada: %s" % raw_body)
			
	elif response_code == 400:
		# Error: saldo insuficiente u otro detalle
		if typeof(data) == TYPE_DICTIONARY and data.has("code") and data["code"] == "INSUFFICIENT_POINTS":
			var msg = "Saldo insuficiente. Tienes %s, necesitas %s" % [data["current_balance"], data["required_amount"]]
			emit_signal("redeem_failed", msg)
		else:
			emit_signal("redeem_failed", "Error 400: %s" % raw_body)
	else:
		emit_signal("redeem_failed", "Error %s: %s" % [response_code, raw_body])

func _on_session_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var raw_body := body.get_string_from_utf8()
	var data = JSON.parse_string(raw_body)
	if response_code == 200:
		if typeof(data) == TYPE_DICTIONARY and data.has("session_id"):
			emit_signal("session_success", data)
		else:
			emit_signal("session_failed", "Respuesta inesperada: " + raw_body)
	else:
		emit_signal("session_failed", "Error %s: %s" % [response_code, raw_body])
