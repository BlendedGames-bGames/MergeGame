extends Node
class_name ApiStory

@onready var http_request: HTTPRequest

signal scene_data_loaded(data: Dictionary, ok: bool) # traer metadata de la escena
signal scene_dialogue_loaded(data: Dictionary, ok: bool) # traer la escena con el dialogo
signal status_server(ok: bool)

var current_mode: String = "info" # "info" o "dialogue"

func get_status_server():
	current_mode = "health"
	var url = "%s/health" % [config.baseUrl]
	http_request.request(url)

func get_start_info(story_id: int):
	current_mode = "info"
	var url = "%s/story/%s/start/info" % [config.dialogueBaseUrl, story_id]
	http_request.request(url)

func get_next_info(scene_id: int):
	current_mode = "info"
	var url = "%s/scene/%s/next/info" % [config.dialogueBaseUrl, scene_id]
	http_request.request(url)

func get_start(story_id: int):
	current_mode = "dialogue"
	var url = "%s/story/%s/start" % [config.dialogueBaseUrl, story_id]
	http_request.request(url)

func get_next(scene_id: int):
	current_mode = "dialogue"
	var url = "%s/scene/%s/next" % [config.dialogueBaseUrl, scene_id]
	http_request.request(url)

func _ready():
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)

func _on_request_completed(result, response_code, headers, body):
	if response_code != 200:
		_emit_error("HTTP %s" % response_code)
		return
	
	var text: String = body.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_emit_error("Respuesta inválida")
		return
	
	var data: Dictionary = parsed
	
	# Decidir qué señal emitir según el modo
	if current_mode == "info":
		if data.has("scene_id"):
			emit_signal("scene_data_loaded", data, true)
		else:
			emit_signal("scene_data_loaded", data, false) # No llego una respuesta válida
	elif current_mode == "dialogue":
		if data.has("dialogue"):
			emit_signal("scene_dialogue_loaded", data, true)
		else:
			emit_signal("scene_dialogue_loaded", data, false)
	else:
		if data.has("status"):
			var status_ok: bool = data["status"] == "ok"
			emit_signal("status_server", status_ok)
		else:
			emit_signal("status_server", false)
			

func _emit_error(msg: String):
	if current_mode == "info":
		emit_signal("scene_data_loaded", {"error": msg}, false)
	else:
		emit_signal("scene_dialogue_loaded", {"error": msg}, false)
