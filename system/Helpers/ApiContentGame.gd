extends Node
class_name ApiContentGame

var baseUrlContent = "https://aracelyu.github.io/game-world-data/"

# Cache para texturas ya descargadas
var cache_textures: Dictionary = {}

# Un único HTTPRequest reutilizable
@onready var http: HTTPRequest = HTTPRequest.new()

func _ready() -> void:
	add_child(http)

# Cargar un JSON remoto desde GitHub Pages
func load_json(url: String) -> Variant:
	if url == "" or url == null:
		return null
	print("LOAD_JSON del API")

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

	print("LLEGO EL JSON")
	return data

# Cargar una imagen remota y convertirla en Texture2D con cache
func load_texture(url: String) -> Texture2D:
	if url == "" or url == null:
		return null

	# Revisar cache primero
	if cache_textures.has(url):
		return cache_textures[url]

	print("Cargando textura desde: ", url)

	var err = http.request(url)
	if err != OK:
		push_error("Error request: %s" % err)
		return null

	var result = await http.request_completed
	var response_code = result[1]
	var body = result[3]

	if response_code != 200:
		push_error("Error al traer imagen: %s" % str(response_code))
		return null

	var img = Image.new()
	var ok = OK
	if url.ends_with(".png"):
		ok = img.load_png_from_buffer(body)
	elif url.ends_with(".jpg") or url.ends_with(".jpeg"):
		ok = img.load_jpg_from_buffer(body)
	else:
		push_error("Formato no soportado en: " + url)
		return null

	if ok != OK:
		push_error("No se pudo cargar imagen desde buffer: " + url)
		return null

	var tex: Texture2D = ImageTexture.create_from_image(img)
	cache_textures[url] = tex
	return tex

# Devuelve la URL completa del JSON del mundo
func get_world_json(dir: String, file: String) -> String:
	return baseUrlContent + dir + "/" + file
