extends Node2D
class_name UIScene

@onready var label_dialogue : Label = %LabelTextDialogue
@onready var label_name_character : Label = %LabelCharacterName
@onready var texture_character : TextureRect = %TextureCharacterScene
@onready var texture_background : TextureRect = %TextureBackgroundScene
@onready var btn_next : Button = %ButtonNextDialogue
@onready var anim_player: AnimationPlayer = $UI/AnimationPlayer
@onready var continue_icon : TextureRect = %ContinueIcon
@onready var container_text : Control = $UI/CanvasLayerSceneWorld/Control/ContainerDialogue

@onready var panel_name : PanelContainer = $UI/CanvasLayerSceneWorld/Control/ContainerDialogue/PanelContainer2
@onready var panel_text : PanelContainer = $UI/CanvasLayerSceneWorld/Control/ContainerDialogue/PanelContainer

# para mantener cache de imgs
var cache: Dictionary = {}
var usage_order: Array = []
var max_size: int = 100

var ruta_characters = config.current_characters_dir
var ruta_backgrounds = config.current_backgrounds_dir

var normal_font: Font
var italic_font: Font
var bold_font: Font
var original_icon_color

# para salto de texto
var is_typing := false
var full_text := ""

# controlar avance
var can_advance := true
var is_transitioning := false
var advancing_lock := false
var scene_finished := false
var changing_scene := false

var current_background := ""
var current_character_texture := ""
var character_original_pos : Vector2

enum DialogueState {
	START,
	DIALOGUE,
	END
}

var state : DialogueState = DialogueState.START
var beats : Array = []
var current_index : int = 0

enum InputPhase {
	TYPING,
	WAITING,
	ADVANCING
}

var input_phase : InputPhase = InputPhase.TYPING

func _ready():
	label_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD
	character_original_pos = texture_character.position
	continue_icon.visible = false
	
	normal_font = load("res://assets/fonts/Nunito-Bold.ttf")
	italic_font = load("res://assets/fonts/Nunito-BlackItalic.ttf")
	bold_font = load("res://assets/fonts/Nunito-Black.ttf")
	
	original_icon_color = continue_icon.self_modulate
	
	var tween = create_tween().set_loops()
	tween.tween_property(continue_icon, "modulate:a", 0.2, 0.6)
	tween.tween_property(continue_icon, "modulate:a", 1.0, 0.6)
	
	if Managernarrative.save_story_data and Managernarrative.current_dialogue: # si llega dialogo
		var dialogue = Managernarrative.current_dialogue
		if typeof(dialogue) == TYPE_DICTIONARY and dialogue.has("dialogue"):
			var dlg = dialogue["dialogue"]
			if typeof(dlg) == TYPE_ARRAY:
				beats = dlg
				state = DialogueState.DIALOGUE
				await _show_current()
			elif typeof(dlg) == TYPE_DICTIONARY and dlg.has("beats"):
				beats = dlg["beats"]
				state = DialogueState.DIALOGUE
				await _show_current()
			else:
				push_warning("Dialogue no tiene beats válidos")
		else:
			push_warning("Dialogue no es un diccionario válido")

func _input(event: InputEvent) -> void:
	if (
		input_phase == InputPhase.ADVANCING
		or advancing_lock
		or scene_finished
		or changing_scene
		or not is_instance_valid(self)
	):
		return
		
	var advance := false
	if event is InputEventKey and event.is_action_pressed("ui_accept") and not event.echo:
		advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif event is InputEventScreenTouch and event.pressed:
		advance = true
		
	if not advance:
		return
		
	match input_phase:
		InputPhase.TYPING:
			# Completar texto, pero NO avanzar
			is_typing = false
			label_dialogue.text = full_text
			continue_icon.visible = true
			input_phase = InputPhase.WAITING
			return
			
		InputPhase.WAITING:
			advancing_lock = true
			input_phase = InputPhase.ADVANCING
			await _on_next()
			if !is_instance_valid(self) or scene_finished:
				return
			await get_tree().create_timer(0.2).timeout
			if !is_instance_valid(self) or scene_finished:
				return
			input_phase = InputPhase.WAITING
			advancing_lock = false

func _on_next() -> void:
	match state:
		DialogueState.DIALOGUE:
			if current_index < beats.size() - 1:
				current_index += 1
				await _show_current()
			else:
				state = DialogueState.END
				_finish_scene()
			

func _show_current() -> void:
	can_advance = false
	is_transitioning = true
	continue_icon.visible = false
	
	var beat = beats[current_index]
	print("MOSTRANDO: ", current_index, " ", beat["type"], " ", beat["text"])
	
	# Fondo primero
	if beat["bg"] != null and beat["bg"] != "":
		await _set_background(beat["bg"])
		if scene_finished:
			return
		await get_tree().create_timer(0.25).timeout
	
	# setear la imagen de character
	await _set_character(beat)
	
	# luego el texto
	_apply_beat_style(beat)
	label_name_character.text = beat["character"]
	label_dialogue.text = ""
	
	if beat["type"] == "pensamiento":
		beat["text"] = "(" + beat["text"] + ")"
	
	await _show_text(beat["text"])
	
	is_transitioning = false
	can_advance = true


func _show_text(text : String) -> void:
	is_typing = true
	full_text = text
	label_dialogue.text = ""
	input_phase = InputPhase.TYPING
	
	for i in text.length():
		if scene_finished:
			return
		if not is_typing:
			break
		label_dialogue.text += text[i]
		await get_tree().create_timer(0.015).timeout
		if !is_instance_valid(self):
			return
		
	label_dialogue.text = full_text
	is_typing = false
	continue_icon.visible = true
	input_phase = InputPhase.WAITING

func _fade_dialogue_in():
	container_text.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(container_text, "modulate:a", 1.0, 0.15)
	await tween.finished

func _reset_style():
	label_name_character.visible = true
	panel_name.visible = true
	label_dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label_dialogue.add_theme_font_override("font", normal_font)
	label_name_character.add_theme_font_override("font", bold_font)
	label_dialogue.add_theme_color_override("font_color",Color(0.1, 0.1, 0.1, 1))
	texture_character.visible = true
	continue_icon.self_modulate = original_icon_color

func _apply_beat_style(beat):
	_reset_style()

	if beat["type"] == null:
		container_text.visible = false
		return

	container_text.visible = true
	match beat["type"]:
		"dialogo":
			label_name_character.visible = true
			panel_name.visible = true
			label_dialogue.add_theme_font_override("font", normal_font)
			panel_text.self_modulate = Color(1,1,1)

		"pensamiento":
			label_name_character.visible = true
			panel_name.visible = true
			label_dialogue.add_theme_font_override("font", normal_font)
			panel_text.self_modulate = Color(1,1,1)

		"narracion":
			label_name_character.visible = false
			panel_name.visible = false
			label_dialogue.add_theme_color_override("font_color", Color(1,1,1,1)) # blanco sólido
			panel_text.self_modulate = Color(0,0,0,0.6) # negro con 70% opacidad
			continue_icon.self_modulate = Color(1,1,1,1) # blanco sólido

func _finish_scene():
	if scene_finished:
		return

	scene_finished = true
	changing_scene = true
	set_process_input(false)
	print("Finalizando escena...")

	var save = Managernarrative.save_story_data
	if save == null:
		push_error("No hay datos de historia para finalizar")
		return

	# Recompensas
	_apply_rewards(save)
	# Progreso narrativo
	await _update_progress(save)
	# Reset de pendientes
	_reset_pending(save)
	# guardar
	_safe_save_all()

	await get_tree().process_frame
	get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")


func _set_character(beat) -> void:
	var emotion = beat["emotion"]
	if emotion == null or emotion == "":
		texture_character.texture = null
		current_character_texture = ""
		return

	# si sale el mismo personaje no cambiarlo
	if current_character_texture == emotion:
		return

	var url = ruta_characters + emotion   # ahora es URL remota
	var tex : Texture2D = await get_texture(url)

	if tex != null:
		current_character_texture = emotion
		texture_character.texture = tex
		texture_character.modulate.a = 0
		texture_character.position = character_original_pos + Vector2(20, 0)

		var tween = create_tween()
		tween.parallel().tween_property(texture_character,"modulate:a", 1.0, 0.25)
		tween.parallel().tween_property(texture_character,"position", character_original_pos, 0.25)
		await tween.finished

		if scene_finished:
			return

func _set_background(name: String):
	container_text.visible = false
	texture_character.visible = false

	if name == "" or name == null:
		texture_background.texture = null
		current_background = ""
		return

	if current_background == name:
		return

	var path = config.current_backgrounds_dir + name
	print("path: ", path)
	var tex = await get_texture(path) # aquí entra el caché
	if tex:
		current_background = name
		anim_player.play("fade_out")
		await anim_player.animation_finished
		if scene_finished:
			return
		texture_background.texture = tex
		print("texture: ", tex)
		anim_player.play("fade_in")
		await anim_player.animation_finished


func _apply_rewards(save):
	Manageruser.subtract_coin(save.pending_coins_required)
	Manageruser.add_exp(save.pending_exp)
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/tithuh-level-up-02-528919.ogg"))

	for reward_id in save.pending_rewards_id:
		var item = ManagerConfig.world_config.get_item_by_id(reward_id)
		if item:
			print("Recompensa: ", item.nombre)
			ManagerStack.add_item_stack(item.item_id)
	ManagerStack.emit_signal("update_icon_stack")

func _update_progress(save):
	save.current_scene_id = save.pending_scene_id
	save.story_id = save.pending_story_id
	
	if current_background != "" and save.current_background != current_background:
		save.current_background = current_background
		
	var path = config.current_backgrounds_dir + current_background
	var tex : Texture2D = await ManagerApi.api_content_game.load_image_from_url(path)
	
	if tex != null:
		print("colocar en ", current_background)
		ManagerConfig.cached_backgrounds[current_background] = tex

func _reset_pending(save):
	save.pending_exp = 0
	save.pending_coins_required = 0
	var nulo : Array[String] = []
	save.pending_rewards_id = nulo
	save.pending_scene_id = -1
	save.pending_story_id = -1

func _safe_save_all():
	# Validar antes de guardar
	if Managernarrative.save_story_data != null:
		Managernarrative.save_story()
	else:
		push_warning("No se guardó historia: datos nulos")

	if Manageruser != null:
		Manageruser.save_global()
	else:
		push_warning("No se guardó global: Manageruser nulo")

	if ManagerGrids.get_grid(ManagerGrids.GridType.MAIN) != null:
		ManagerGrids.save_game()
	else:
		push_warning("No se guardó juego: grilla principal nula")

'''Método que sirva de caché para img de la escena'''
func get_texture(url: String) -> Texture2D:
	print("entrar a get_texture")
	if cache.has(url):
		# Actualizar orden de uso
		usage_order.erase(url)
		usage_order.append(url)
		return cache[url]

	var tex : Texture2D = await ManagerApi.api_content_game.load_image_from_url(url)
	if tex:
		# Si el caché está lleno, eliminar el menos usado
		if usage_order.size() >= max_size:
			var oldest = usage_order.pop_front()
			cache.erase(oldest)

		# Guardar nuevo
		cache[url] = tex
		usage_order.append(url)
	return tex
