extends Node
class_name ApiStory

var req_info := HTTPRequest.new()
var req_dialogue := HTTPRequest.new()
var req_health := HTTPRequest.new()

signal scene_data_loaded(data: Dictionary, ok: bool) # traer metadata de la escena
signal scene_dialogue_loaded(data: Dictionary, ok: bool) # traer la escena con el dialogo
signal status_server(ok: bool)

var baseUrl = "https://modulonarrativa.onrender.com"
var dialogueBaseUrl = baseUrl + "/api/game"


func _ready():
	add_child(req_info)
	add_child(req_dialogue)
	add_child(req_health)
	req_info.request_completed.connect(_on_info_completed)
	req_dialogue.request_completed.connect(_on_dialogue_completed)
	req_health.request_completed.connect(_on_health_completed)

func get_status_server():
	if req_health.get_http_client_status() == HTTPClient.STATUS_REQUESTING:
		return
	var url = "%s/api/health" % [baseUrl]
	req_health.request(url)

func get_start_info(story_id: int):
	if req_info.get_http_client_status() == HTTPClient.STATUS_REQUESTING:
		return
	var url = "%s/story/%s/start/info" % [dialogueBaseUrl, story_id]
	req_info.request(url)

func get_next_info(scene_id: int):
	if req_info.get_http_client_status() == HTTPClient.STATUS_REQUESTING:
		return
	var url = "%s/scene/%s/next/info" % [dialogueBaseUrl, scene_id]
	req_info.request(url)

func get_start(story_id: int):
	if req_dialogue.get_http_client_status() == HTTPClient.STATUS_REQUESTING:
		return
	var url = "%s/story/%s/start" % [dialogueBaseUrl, story_id]
	req_dialogue.request(url)

func get_next(scene_id: int):
	if req_dialogue.get_http_client_status() == HTTPClient.STATUS_REQUESTING:
		return
	var url = "%s/scene/%s/next" % [dialogueBaseUrl, scene_id]
	req_dialogue.request(url)

func _on_info_completed(result, response_code, headers, body):
	if response_code != 200:
		emit_signal("scene_data_loaded", {}, false)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		emit_signal("scene_data_loaded", {}, false)
		return
	emit_signal("scene_data_loaded", parsed, true)
	
func _on_dialogue_completed(result, response_code, headers, body):
	if response_code != 200:
		print("fue incorrecto dialogue")
		emit_signal("scene_dialogue_loaded", {}, false)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	print("fue correcto dialogue")
	emit_signal("scene_dialogue_loaded", data, true)
	
func _on_health_completed(result, response_code, headers, body):
	if response_code != 200:
		emit_signal("status_server", false)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	emit_signal("status_server", data.get("status", "") == "ok")
