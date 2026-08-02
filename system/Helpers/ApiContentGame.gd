extends Node
class_name ApiContentGame

var baseUrlContent = "https://aracelyu.github.io/game-world-data/"

# Cache para texturas ya descargadas
var cache_textures: Dictionary = {}

# gestor de descargar
const MAX_DOWNLOADS := 64
var _download_queue: Array = [] # cosa de descargas
var _active_downloads := 0
var _completed_downloads := 0
var _total_downloads := 0

signal preload_finished

#saber cuantas recursos se descargaron
var num_resources = 0

# para json
@onready var http: HTTPRequest = HTTPRequest.new()
var _http_pool: Array[HTTPRequest] = []

func _ready():
	add_child(http)

	for i in MAX_DOWNLOADS: # inicializo
		var req := HTTPRequest.new()
		add_child(req)
		_http_pool.append(req)
	
func create_http() -> HTTPRequest:
	var req := HTTPRequest.new()
	add_child(req)
	return req

# Cargar un JSON remoto desde GitHub Pages
func load_json(url: String) -> Variant:
	if url == "" or url == null:
		return null
		
	var err = http.request(url)
	if err != OK:
		push_error("Error request: %s" % err)
		return null

	var result = await http.request_completed
	var response_code = result[1]
	var body = result[3]

	if response_code != 200:
		push_error("Error al traer JSON: %s" % str(response_code))
		return null

	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY and typeof(data) != TYPE_ARRAY:
		push_error("JSON inválido")
		return null

	return data

'''Método que tra una imagen'''
func load_image_from_url(url: String) -> Texture2D:
	var http := HTTPRequest.new()
	add_child(http)

	var err := http.request(url)
	if err != OK:
		push_error("Error iniciando descarga: %s" % err)
		return null

	var result = await http.request_completed
	var response_code = result[1]
	var body = result[3]

	if response_code != 200:
		push_error("Error HTTP %d al traer imagen: %s" % [response_code, url])
		return null

	var img := Image.new()
	var ok := OK

	if url.ends_with(".png"):
		ok = img.load_png_from_buffer(body)
	elif url.ends_with(".jpg") or url.ends_with(".jpeg"):
		ok = img.load_jpg_from_buffer(body)
	else:
		ok = FAILED

	if ok == OK:
		return ImageTexture.create_from_image(img)
	else:
		push_error("No se pudo convertir la imagen: " + url)
		return null



'''Método para cargar todas las imagenes'''
func preload_world_assets(data:Dictionary, world_entry:Dictionary):
	var urls:Array = []
	
	urls.append(world_entry["other"] + data.get("texture_world",""))
	urls.append(world_entry["other"] + data.get("texture_slot",""))
	urls.append(world_entry["other"] + data.get("texture_slot_inv",""))
	urls.append(world_entry["other"] + data.get("bloqueo_parcial",""))
	urls.append(world_entry["other"] + data.get("bloqueo_completo",""))

	urls.append(world_entry["background"] + data.get("texture_main_world",""))
	urls.append(world_entry["background"] + data.get("texture_board_world",""))
	
	num_resources += 7
	
	for item in data.get("items",[]):
		urls.append(world_entry["items"] + item.get("icono",""))
		num_resources += 1
		
	for character in data.get("characters",[]):
		urls.append(world_entry["characters"] + character.get("portrait",""))
		num_resources += 1
		
	# eliminar repetidos
	var unique := {}

	for url in urls:
		if !url.is_empty():
			unique[url] = true

	urls = unique.keys()

	# preparar para descargas simultaneas
	_download_queue = urls
	_total_downloads = urls.size()
	_completed_downloads = 0
	_active_downloads = 0

	for i in min(MAX_DOWNLOADS, _http_pool.size()):
		_start_next_download(_http_pool[i])

	await preload_finished
		
'''Método para comenzar la descargar'''
func _start_next_download(http:HTTPRequest):
	if _download_queue.is_empty():
		return

	var url:String = _download_queue.pop_front()
	_active_downloads += 1

	# Limpiar conexiones anteriores
	if http.request_completed.is_connected(_on_download_finished):
		http.request_completed.disconnect(_on_download_finished)

	http.request_completed.connect(
		_on_download_finished.bind(http, url),
		CONNECT_ONE_SHOT
	)

	var err := http.request(url)
	if err != OK:
		push_error("Error iniciando descarga: " + url)

		_active_downloads -= 1
		_completed_downloads += 1
		_start_next_download(http)

'''Método para traer la imagen y guardarla en caché antes de finalizar e iniciar otra descarga'''
func _on_download_finished(
	result:int,
	response_code:int,
	headers:PackedStringArray,
	body:PackedByteArray,
	http:HTTPRequest,
	url:String
):
	if response_code == 200:
		var img := Image.new()
		var ok := OK

		if url.ends_with(".png"):
			ok = img.load_png_from_buffer(body)

		elif url.ends_with(".jpg") or url.ends_with(".jpeg"):
			ok = img.load_jpg_from_buffer(body)

		else:
			ok = FAILED

		if ok == OK:
			cache_textures[url] = ImageTexture.create_from_image(img)
		else:
			push_error("No se pudo convertir: " + url)

	else:
		push_error("HTTP %d %s" % [response_code, url])

	_completed_downloads += 1
	_active_downloads -= 1

	# reutilizar el mismo HTTPRequest
	_start_next_download(http)

	if _completed_downloads == _total_downloads:
		preload_finished.emit()

# Devuelve la URL completa del JSON del mundo
func get_world_json(dir: String, file: String) -> String:
	return baseUrlContent + dir + "/" + file

func get_texture(url:String) -> Texture2D:
	return cache_textures.get(url)
