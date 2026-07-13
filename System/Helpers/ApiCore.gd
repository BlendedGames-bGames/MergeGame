extends Node
class_name ApiCore

signal whoami_success(data: Dictionary)
signal whoami_failed(error: String)
signal points_success(data: Array)
signal points_failed(error: String)
signal preview_success(data: Dictionary)
signal preview_failed(error: String)
signal redeem_success(data: Dictionary)
signal redeem_failed(error: String)

signal session_success(data: Dictionary) # start
signal session_end(data: Dictionary) # end
signal session_failed(error: String) # failed start

var req_whoami := HTTPRequest.new()
var req_point := HTTPRequest.new()
var req_preview := HTTPRequest.new()
var req_redeem := HTTPRequest.new()
var req_session := HTTPRequest.new()
var req_game_log := HTTPRequest.new()

enum SessionRequestType { NONE, START, END }
var session_request_type = SessionRequestType.NONE

var rute_core = "https://lsg.diinf.usach.cl/lsg-core-api"
var rute_auth: String = "https://lsg.diinf.usach.cl/lsg-auth"
var ID_GAME = 26
const VERSION = "1.0.0"

func _ready():
	add_child(req_whoami)
	add_child(req_point)
	add_child(req_preview)
	add_child(req_redeem)
	add_child(req_session)
	add_child(req_game_log)
	req_whoami.request_completed.connect(_on_whoami_completed)
	req_point.request_completed.connect(_on_points_completed)
	req_preview.request_completed.connect(_on_preview_completed)
	req_redeem.request_completed.connect(_on_redeem_completed)
	req_session.request_completed.connect(_on_session_completed)
	req_game_log.request_completed.connect(_on_game_log_completed)

# Método auxiliar
func _handle_response(response_code: int, body: PackedByteArray, expected_type: int, success_signal: String, fail_signal: String) -> void:
	var raw_body = body.get_string_from_utf8()
	if response_code == 200:
		var data = JSON.parse_string(raw_body)
		if typeof(data) == expected_type:
			emit_signal(success_signal, data)
		else:
			emit_signal(fail_signal, "Respuesta inesperada: %s" % raw_body)
	else:
		emit_signal(fail_signal, "Error %s: %s" % [response_code, raw_body])

# Requests
'''Método para verificar si el token sigue válido, además de obtener la info del usuario'''
func whoami(token: String) -> void:
	var url = rute_auth + "/whoami"
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_whoami.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("whoami_failed", "Error al enviar request: %s" % err)

'''Método para obtener puntos del usuario en cada dimensión'''
func get_points(token: String, id_players: int) -> void:
	var url = rute_core + "/players/%s/attributes/points" % id_players
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_point.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("points_failed", "Error al enviar request: %s" % err)

'''Método para consultar si se puede realizar el canje de una mecanica'''
func preview(token: String, id_players: int, item_data: Dictionary) -> void:
	var url = rute_core + "/videogames/%s/players/%s/redeem/preview" % [ID_GAME, id_players]
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify(item_data)
	var err = req_preview.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		emit_signal("preview_failed", "Error al enviar request: %s" % err)

'''Método para canjear los puntos en la mecanica'''
func redeem(token: String, id_players: int, item_data: Dictionary) -> void:
	var url = rute_core + "/videogames/%s/players/%s/redeem" % [ID_GAME, id_players]
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify(item_data)
	var err = req_redeem.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		emit_signal("redeem_failed", "Error al enviar request: %s" % err)

'''Método para iniciar sesión'''
func start_session(token:String, id_players:int):
	var url = rute_core + "/videogames/%s/players/%s/sessions" % [ID_GAME, id_players]
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify({
		"started_at": Time.get_datetime_string_from_system(true),
		"session_metrics": {},
		"plugin_version": VERSION,
		"settings": {}
	})
	session_request_type = SessionRequestType.START
	req_session.request(url, headers, HTTPClient.METHOD_POST, body)

'''Método para terminar sesión'''
func end_session(token:String, id_players:int, session_id:int):
	var url = rute_core + "/videogames/%s/players/%s/sessions/%s/end" % [ID_GAME, id_players, session_id]
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify({
		"ended_at": Time.get_datetime_string_from_system(true)
	})
	session_request_type = SessionRequestType.END
	req_session.request(url, headers, HTTPClient.METHOD_PATCH, body)

'''Método para enviar los logs que se hayan realizado durante una sesión'''
func post_game_log(payload: Dictionary, token: String):
	var url = rute_core + "/game-logs/sessions"
	var headers = [
		"Authorization: Bearer %s" % token,
		"Content-Type: application/json"
	]
	var body = JSON.stringify(payload)
	var err = req_game_log.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		print("Error al enviar game log: ", err)
		
	return req_game_log

# Handlers (reciben las respuestas http)
func _on_whoami_completed(result, response_code, headers, body):
	_handle_response(response_code, body, TYPE_DICTIONARY, "whoami_success", "whoami_failed")

func _on_points_completed(result, response_code, headers, body):
	_handle_response(response_code, body, TYPE_ARRAY, "points_success", "points_failed")

func _on_preview_completed(result, response_code, headers, body):
	_handle_response(response_code, body, TYPE_DICTIONARY, "preview_success", "preview_failed")

func _on_redeem_completed(result, response_code, headers, body):
	var raw_body: String = body.get_string_from_utf8()
	var data = JSON.parse_string(raw_body)
	if response_code == 200:
		if typeof(data) == TYPE_DICTIONARY and data.has("status") and data["status"] == "redeemed":
			emit_signal("redeem_success", data)
		else:
			emit_signal("redeem_failed", "Respuesta inesperada: %s" % raw_body)
	elif response_code == 400:
		if typeof(data) == TYPE_DICTIONARY and data.has("code") and data["code"] == "INSUFFICIENT_POINTS":
			var msg = "Saldo insuficiente. Tienes %s, necesitas %s" % [data["current_balance"], data["required_amount"]]
			emit_signal("redeem_failed", msg)
		else:
			emit_signal("redeem_failed", "Error 400: %s" % raw_body)
	else:
		emit_signal("redeem_failed", "Error %s: %s" % [response_code, raw_body])

func _on_session_completed(result, response_code, headers, body):
	var raw_body = body.get_string_from_utf8()
	if response_code != 200:
		emit_signal("session_failed", "Error %s: %s" % [response_code, raw_body])
		return

	var data = JSON.parse_string(raw_body)
	match session_request_type:
		SessionRequestType.START:
			if typeof(data) == TYPE_DICTIONARY and data.has("id_session") and data.get("status", "") == "started":
				Manageruser.reset_session_metrics() # reiniciar métricas al empezar
				emit_signal("session_success", data)
			else:
				emit_signal("session_failed", "Respuesta inesperada: %s" % raw_body)
		SessionRequestType.END:
			if typeof(data) == TYPE_DICTIONARY and data.has("id_session") and data.get("status", "") == "ended":
				Manageruser.reset_session_metrics() # esto es limpieza
				emit_signal("session_end", data)
			else:
				emit_signal("session_failed", "Respuesta inesperada: %s" % raw_body)

	session_request_type = SessionRequestType.NONE

func _on_game_log_completed(result, response_code, headers, body):
	var raw_body = body.get_string_from_utf8()
	if response_code == 200 or response_code == 201:
		var data = JSON.parse_string(raw_body)
		print("Log enviado con éxito: ", data)
	else:
		print("Error al enviar log (%s): %s" % [response_code, raw_body])
