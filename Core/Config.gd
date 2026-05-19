extends Node
class_name Config

var list_worlds: Array = []
var current_world_res: String = ""
var current_world_dir: String = ""
var current_characters_dir: String = ""
var current_backgrounds_dir: String = ""

func _ready():
	_scan_worlds()

func _scan_worlds():
	var root_path = "res://World/"
	var dir = DirAccess.open(root_path)
	if dir == null:
		push_error("No se pudo abrir carpeta de mundos")
		return

	dir.list_dir_begin()
	var folder_name = dir.get_next()
	while folder_name != "":
		print("folder_name: ", folder_name)
		if dir.current_is_dir() and not folder_name.begins_with("."):
			var world_dir = root_path + folder_name + "/"
			var world_entry: Dictionary = {"dir": world_dir}
			# Buscar archivo RAÍX .tres o .json
			var tres_path = world_dir + folder_name.to_lower() + ".tres"
			var json_path = world_dir + folder_name.to_lower() + ".json"
			if FileAccess.file_exists(tres_path):
				print("existe .tres: ", tres_path )
				world_entry["res"] = tres_path
			elif FileAccess.file_exists(json_path):
				print("existe .json: ", json_path)
				world_entry["json"] = json_path
				world_entry["type"] = "json"
				
			# Rutas de assets
			world_entry["characters"] = world_dir + "assets/characters/"
			world_entry["backgrounds"] = world_dir + "assets/background/"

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
