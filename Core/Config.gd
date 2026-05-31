extends Node
class_name Config

var list_worlds: Array = []
var current_world_res: String = ""
var current_world_dir: String = ""
var current_characters_dir: String = ""
var current_backgrounds_dir: String = ""

const ref1 = preload("res://World/World1/world1.tres")

func _ready():
	_scan_worlds()
	
	# Configuraciones de tamaño
	if OS.get_name() == "Android":
		ProjectSettings.set_setting("display/window/stretch/mode", "expand")
		ProjectSettings.set_setting("display/window/stretch/aspect", "expand")
	else:
		ProjectSettings.set_setting("display/window/stretch/mode", "2d")
		ProjectSettings.set_setting("display/window/stretch/aspect", "keep")

func _scan_worlds():
	var root_path = "res://World/"
	var dir = DirAccess.open(root_path)
	if dir == null:
		push_error("No se pudo abrir carpeta de mundos")
		return
		
	dir.list_dir_begin()
	var folder_name = dir.get_next()
	while folder_name != "":
		if dir.current_is_dir() and not folder_name.begins_with("."):
			var world_dir = root_path + folder_name + "/"
			var world_entry: Dictionary = {"dir": world_dir}
			
			# Convención: archivo raíz = nombre carpeta en minúsculas, es decir, Mundo1 -> mundo1.json o Mundo_OLA -> mundo.ola.tres
			var base_name = folder_name.to_lower()
			var tres_path = world_dir + base_name + ".tres"
			var json_path = world_dir + base_name + ".json"
			
			#print("Buscando archivo raíz en: ", tres_path, " y ", json_path)
			#print("Buscando archivo raíz en: ", tres_path, " -> existe? ", FileAccess.file_exists(tres_path))
			
			if FileAccess.file_exists(tres_path):
				print("Mundo encontrado (.tres): ", tres_path)
				world_entry["res"] = tres_path
			elif FileAccess.file_exists(json_path):
				print("Mundo encontrado (.json): ", json_path)
				world_entry["json"] = json_path
				world_entry["type"] = "json"
				
			# Rutas de assets
			world_entry["characters"] = world_dir + "assets/characters/"
			world_entry["backgrounds"] = world_dir + "assets/background/"
			
			# Solo agregar si encontró raíz válido
			if world_entry.has("res") or world_entry.has("json"):
				list_worlds.append(world_entry)
				
		folder_name = dir.get_next()
	dir.list_dir_end()
	
	# Elegir el primero como mundo actual por defecto
	if list_worlds.size() > 0:
		var first = list_worlds[0]
		current_world_res = first.get("res", first.get("json", ""))
		current_world_dir = first["dir"]
		current_characters_dir = first["characters"]
		current_backgrounds_dir = first["backgrounds"]

# URL de donde se obtiene el dialogo
var baseUrl = "https://modulonarrativa.onrender.com"
var dialogueBaseUrl = baseUrl + "/game"

var rute_auth = "https://lsg.diinf.usach.cl/lsg-auth"
var rute_core = "https://lsg.diinf.usach.cl/lsg-core-api"

# id de videojuego
var ID_GAME = 26

var MAIN_ANCHO = 7
var MAIN_LARGO = 9
var INV_ANCHO = 5
var INV_LARGO = 4
