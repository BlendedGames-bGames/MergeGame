extends Control
class_name StoryHub

signal update_modal(data: Dictionary)

var panelstories_open : bool = false
var loading_story := false
var cached_scene_info : Dictionary = {}

@onready var area : ColorRect = $Area
@onready var modal_story : PanelContainer = $PanelModalStory
@onready var btn_start_modal : Button = %ButtonStartModal
@onready var btn_to_board : Button = $ButtonToBoard
@onready var btn_to_main : Button = $ButtonToMain
@onready var btn_start : Button
@onready var label_status: Label = %LabelStatusServer
@onready var bg_main : TextureRect = $TextureBgMain
@onready var object_animated : Node2D = $ObjtAnimated

func _ready() -> void:
	btn_start_modal.pressed.connect(_open_panelstories)
	area.gui_input.connect(_on_overlay_clicked)
	btn_to_board.pressed.connect(_to_go_board)
	btn_to_main.pressed.connect(_to_go_main)
	modal_story.closed_modal.connect(_closed_panelstories)
	
	ManagerApi.api_story.scene_data_loaded.connect(_on_scene_data)
	ManagerApi.api_story.status_server.connect(check_status)
	update_modal.connect(modal_story.setup_modal)
	ManagerApi.api_story.get_status_server()
	
	# Cargar la imagen del main y los objetos animados <<<
	var world : WorldConfig = ManagerConfig.world_config
	if world != null and world.texture_main_world:
		bg_main.texture = world.texture_main_world
	_spawn_animated_objects(world.animated_objects)
	
func _update_modal(scene_info: Dictionary):
	if scene_info.is_empty():
		return
	
	var save : SaveStory = Managernarrative.save_story_data
	var world : WorldConfig = ManagerConfig.world_config
	var reward_item : RewardConfigItem = world.reward_config.get_reward(
		scene_info["chapter_number"], 
		scene_info["scene_number"]
		)
		
	if reward_item == null:
		var payload := {
			"scene_name": "FIN DE LA HISTORIA",
			"exp": 0,
			"coins_required": 0,
			"rewards_id": [],
			"story_id": int(scene_info["story_id"]),
			"scene_id": int(scene_info["scene_id"]),
			"end_story": true   # flag especial
		}
		emit_signal("update_modal", payload)
		return

		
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
	# recién guardo la histoia cuando termine de obtener la recompensas

func check_status(ok: bool):
	if ok:
		label_status.text = "ESTADO: ACTIVO"
	else:
		label_status.text = "ESTADO: INACTIVO"

func _on_scene_data(data: Dictionary, ok: bool):
	loading_story = false
	if not ok:
		modal_story.show_error()
		emit_signal("update_modal", null)
		return
	_update_modal(data)
	cached_scene_info = data
	if not panelstories_open:
		_show_panel()


func _open_panelstories():
	if panelstories_open:
		_closed_panelstories()
		return
	if not cached_scene_info.is_empty(): # Si ya hay información se muestra
		_update_modal(cached_scene_info)
		ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
		_show_panel()
		return
		
	if loading_story:
		return
	loading_story = true
	modal_story.show_loading() # se muestra el modal con información nula
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	_show_panel()
	var save = Managernarrative.load_story()
	if save.current_scene_id == -1:
		ManagerApi.api_story.get_start_info(save.story_id)
	else:
		ManagerApi.api_story.get_next_info(save.current_scene_id)

func _closed_panelstories():
	_hide_panel()
	
func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_panelstories()
		
func _to_go_board():
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	get_tree().change_scene_to_file("res://ui/board/UIBoard.tscn")
		
func _to_go_main():
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	get_tree().change_scene_to_file("res://ui/main/Main.tscn")
	
func _show_panel():
	modal_story.visible = true
	area.visible = true
	panelstories_open = true

func _hide_panel():
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	modal_story.visible = false
	area.visible = false
	panelstories_open = false

func _spawn_animated_objects(objects: Array[AnimatedObjectConfig]):
	print("Entrando a limpiar!")
	# Limpia objetos previos si ya existían
	for child in object_animated.get_children():
		if child is AnimatedSprite2D or TextureRect:
			child.queue_free()

	# Instancia cada objeto animado
	for obj in objects:
		if obj.src.ends_with(".png") or obj.src.ends_with(".jpg"):
			# es una imagen
			continue
		else:
			print("Colocando objeto!")
			var anim_sprite = AnimatedSprite2D.new()
			anim_sprite.sprite_frames = load(obj.src)
			anim_sprite.position = obj.position
			print("posicion: ", obj.position)
			anim_sprite.scale = obj.scale
			anim_sprite.z_index = obj.z_index
			anim_sprite.play("default") # nombre de la animación en SpriteFrames
			bg_main.add_child(anim_sprite)
