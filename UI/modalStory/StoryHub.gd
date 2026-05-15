extends Control
class_name StoryHub

signal update_modal(data: Dictionary)

var panelstories_open : bool = false
var apiStory : ApiStory

@onready var area : ColorRect = $Area
@onready var modal_story : PanelContainer = $PanelModalStory
@onready var btn_start_modal : Button = %ButtonStartModal
@onready var btn_to_board : Button = $ButtonToBoard
@onready var btn_to_main : Button = $ButtonToMain
@onready var btn_start : Button
@onready var label_status: Label = %LabelStatusServer

func _ready() -> void:
	btn_start_modal.pressed.connect(_open_panelstories)
	area.gui_input.connect(_on_overlay_clicked)
	btn_to_board.pressed.connect(_to_go_board)
	btn_to_main.pressed.connect(_to_go_main)
	modal_story.closed_modal.connect(_closed_panelstories)
	apiStory = ApiStory.new()
	add_child(apiStory)
	apiStory.scene_data_loaded.connect(_on_scene_data)
	apiStory.status_server.connect(check_status)	
	update_modal.connect(modal_story.setup_modal)
	
	# llamar para ver el estado
	apiStory.get_status_server()


func check_status(ok: bool):
	if ok:
		label_status.text = "ESTADO: ACTIVO"
	else:
		label_status.text = "ESTADO: INACTIVO"

func _closed_panelstories():
	modal_story.visible = false
	panelstories_open = false
	area.visible = false

func _open_panelstories():
	if not panelstories_open:
		modal_story.visible = true
		area.visible = true
		_setup_panelstories()
	else:
		modal_story.visible = false
		area.visible = false
		
	panelstories_open = !panelstories_open
	
func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_panelstories()
		
func _to_go_board():
		get_tree().change_scene_to_file("res://ui/board/UIBoard.tscn")
		
func _to_go_main():
	get_tree().change_scene_to_file("res://ui/main/Main.tscn")

'''Método para colocar la información de al escena'''
func _setup_panelstories():
	var save : SaveStory = Managernarrative.load_story()
	if save.current_scene_id == -1:
		# Primera vez: pedir inicio con story_id
		apiStory.get_start_info(save.story_id)
	else:
		# Continuar: pedir siguiente escena con scene_id
		apiStory.get_next_info(save.current_scene_id)
	
func _on_scene_data(data: Dictionary, ok: bool):
	if ok:
		_update_modal(data)
	else:
		print("No hay datos de escena:", data)
		# Aquí hay que pasar un mensaje en el modal: "Fin de la historia" o "Historia no encontrada"
	
func _update_modal(scene_info: Dictionary):
	if scene_info.is_empty():
		return
	
	var save : SaveStory = Managernarrative.save_story_data
	var world : WorldConfig = ManagerConfig.world_config
	var reward_item : RewardConfigItem = world.reward_config.get_reward(
		scene_info["chapter_number"], 
		scene_info["scene_number"]
		)
		
	save.pending_exp = (reward_item.exp) if reward_item != null else 0
	save.pending_coins_required = (reward_item.coins_required) if reward_item != null else 0
	save.pending_rewards_id = (reward_item.rewards_id) if reward_item != null else []
	save.pending_scene_id = int(scene_info["scene_id"])
	save.pending_story_id = int(scene_info["story_id"])
		
	# Construir diccionario con todo lo que necesita ModalStory
	var payload := {
		"scene_name": scene_info.get("scene_name", "???"),
		"exp": (reward_item.exp) if reward_item != null else 0,
		"coins_required": (reward_item.coins_required) if reward_item != null else 0,
		"rewards_id": (reward_item.rewards_id) if reward_item != null else [],
		"story_id": save.story_id,
		"scene_id": save.current_scene_id
	}
	emit_signal("update_modal", payload)
	# recién guardo la histoeia cuando termine de obtener la recompensas
