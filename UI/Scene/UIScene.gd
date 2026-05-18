extends Node2D
class_name UIScene

@onready var label_dialogue : Label = %LabelTextDialogue
@onready var texture_character : TextureRect = %TextureCharacterScene
@onready var texture_background : TextureRect = %TextureBackgroundScene
@onready var btn_next : Button = %ButtonNextDialogue
@onready var anim_player: AnimationPlayer = $UI/AnimationPlayer

var ruta_characters = config.current_world_dir + "/assets/characters/"
var ruta_backgrounds = config.current_world_dir + "/assets/background/"

enum DialogueState {
	START,        # Preparando escena (background inicial, etc.)
	DIALOGUE,     # Mostrando beats uno por uno
	TRANSITION   # Cambiando fondo o preparando cierre
}

var state : DialogueState = DialogueState.START
var beats : Array = []
var current_index : int = 0
var can_advance := true

func _ready():
	label_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD
	if Managernarrative.save_story_data and Managernarrative.current_dialogue:
		var dialogue = Managernarrative.current_dialogue
		if typeof(dialogue) == TYPE_DICTIONARY and dialogue.has("dialogue"):
			var dlg = dialogue["dialogue"]
			if typeof(dlg) == TYPE_ARRAY:
				beats = dlg
				state = DialogueState.DIALOGUE
				_show_current()
			elif typeof(dlg) == TYPE_DICTIONARY and dlg.has("beats"):
				beats = dlg["beats"]
				state = DialogueState.DIALOGUE
				_show_current()
			else:
				push_warning("Dialogue no tiene beats válidos")
		else:
			push_warning("Dialogue no es un diccionario válido")


func _input(event: InputEvent) -> void:
	if not can_advance:
		return

	if state not in [DialogueState.DIALOGUE, DialogueState.TRANSITION]:
		return

	var advance := false

	if event is InputEventKey:
		if event.is_action_pressed("ui_accept") and not event.echo:
			advance = true

	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance = true

	elif event is InputEventScreenTouch:
		if event.pressed:
			advance = true

	if advance:
		can_advance = false
		_on_next()

		# Si la escena cambió/destruyó, salir
		if not is_inside_tree():
			return

		await get_tree().create_timer(0.1).timeout

		if is_instance_valid(self):
			can_advance = true

func _on_next():
	match state:
		DialogueState.DIALOGUE:
			if current_index < beats.size() - 1:
				current_index += 1
				_show_current()
			else:
				state = DialogueState.TRANSITION
				_handle_transition()
		DialogueState.TRANSITION:
			_finish_scene()

func _show_current():
	var beat = beats[current_index]

	print("MOSTRANDO: ", current_index, " ", beat["type"], " ", beat["text"])

	label_dialogue.text = beat["text"]

	if beat["character"] != null and beat["character"] != "":
		_set_character(beat["character"])
	else:
		texture_character.texture = null

func _handle_transition():
	print("preparando transicion...")
	texture_character.texture = null
	var dialogue = Managernarrative.current_dialogue
	if dialogue.has("dialogue"):
		var dlg = dialogue["dialogue"]
		if dlg.has("final_background"):
			_set_background(dlg["final_background"])

	label_dialogue.text = "Fin de la escena..."

func _finish_scene():
	print("preparando para finalizar la escena...")
	var save = Managernarrative.save_story_data
	
	# Aplicar recompensas y demás
	Manageruser.subtract_coin(save.pending_coins_required)
	Manageruser.add_exp(save.pending_exp)
	
	for reward_id in save.pending_rewards_id:
		var item = ManagerConfig.world_config.get_item_by_id(reward_id)
		if item:
			print("recompensa: ", item.nombre)
			ManagerStack.add_item_stack(item.item_id)
	ManagerStack.emit_signal("update_icon_stack")
	
	# Actualizar progreso
	save.current_scene_id = save.pending_scene_id
	save.story_id = save.pending_story_id
	
	# setear default de recompensas
	save.pending_exp =  0
	save.pending_coins_required =  0
	var nulo : Array[String] = []
	save.pending_rewards_id = nulo
	save.pending_scene_id = -1
	save.pending_story_id = -1
	
	Managernarrative.save_story()
	Manageruser.save_global()
	ManagerGrids.save_game()
	
	# Volver a StoryHub
	get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")

func _set_character(name: String):
	if name == "" or name == null:
		texture_character.texture = null
		return
	var path = ruta_characters + name + ".png"
	if ResourceLoader.exists(path):
		texture_character.texture = load(path)
	else:
		texture_character.texture = null

func _set_background(name: String):
	if name == "" or name == null:
		texture_background.texture = null
		return
	var path = ruta_backgrounds + name + ".png"
	if ResourceLoader.exists(path):
		# Fade-out actual fondo
		anim_player.play("fade_out")
		await anim_player.animation_finished
		texture_background.texture = load(path)
		# Fade-in nuevo fondo
		anim_player.play("fade_in")
