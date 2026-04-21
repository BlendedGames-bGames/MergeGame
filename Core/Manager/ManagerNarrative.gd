extends Node
class_name ManagerNarrative

enum State {
	IDLE,
	BOOK,
	LOADING,
	DIALOGUE,
	REWARD
}

signal state_changed(new_state)

var current_state: State = State.IDLE

# referencias
var current_scene_data
var dialogue_data

# nodos externos (inyectados o buscados)
@onready var dialogue = Dialogue.new()

func _ready():
	add_child(dialogue)
	apiClient.json_recibido.connect(_on_json_recibido)
	dialogue.dialogo_terminado.connect(_on_dialogue_finished)

func change_state(new_state: State):
	current_state = new_state
	emit_signal("state_changed", new_state)

func start_scene(scene_data):
	print("entro a start_scene")
	if Manageruser.get_coin() < scene_data.costo_coin:
		print("No tienes coins")
		return
	
	Manageruser.add_coin(-scene_data.costo_coin)
	current_scene_data = scene_data
	
	var recompensas = scene_data.recompensas
	
	change_state(State.LOADING)
	
	var archivo = scene_data.nombre_archivo
	apiClient.get_json(archivo)


func _on_dialogue_finished():
	change_state(State.REWARD)
	
	# recompensas
	Manageruser.add_exp(current_scene_data.experiencia)
	
	# avanzar escena
	var world = Managergrids.world_config
	world.current_scene_index += 1
	
	Managergrids.request_save()
	
	change_state(State.IDLE)

func _on_json_recibido(data: Dictionary):
	print("JSON RECIBIDO:", data)
	dialogue_data = data
	change_state(State.DIALOGUE)
	dialogue.iniciar(data, 0) # siempre desde 0
