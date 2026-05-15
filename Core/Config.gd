extends Node
class_name Config

# Carpetas de mundos
var world_1_dir: String = "res://World/World1/"
var world_2_dir: String = "res://World/World2/"

# Recursos de mundos (.tres)
var world_1_res: String = world_1_dir + "world_1.tres"
var world_2_res: String = world_2_dir + "world_2.tres"

# Save global
var save_global: String = "user://savegame_global.tres"

# Mundo actual cargado
var current_world_res: String = world_1_res
var current_world_dir: String = world_1_dir

# Lista de mundos
var list_worlds : Array = [
	{"dir": world_1_dir, "res": world_1_res},
	{"dir": world_2_dir, "res": world_2_res}
]

# URL de donde se obtiene el dialogo
var baseUrl = "https://modulonarrativa.onrender.com"
var dialogueBaseUrl = baseUrl + "/game"

var rute_auth = "https://lsg.diinf.usach.cl/lsg-auth"
var rute_core = "https://lsg.diinf.usach.cl/lsg-core-api"
