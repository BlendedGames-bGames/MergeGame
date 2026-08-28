extends PanelContainer
class_name ContainerStore

signal go_back
signal item_redeemed() # para actualizar el icono si se canjea en board

@export var main : StoreLSG

@onready var button_goback : Button = %ButtonGoback
@onready var vboxcontainer : VBoxContainer = %VBoxContainerOptionItem

var selected_button : Button = null
var original_style : StyleBox = null
var original_hover : StyleBox = null

var current_item : String = ""# id del item

func _ready() -> void:
	#print("Entra a container store")
	# traer la tienda de ese mundo
	if not main.open_store.is_connected(_fill_store):
		main.open_store.connect(_fill_store)
	button_goback.pressed.connect(_go_back)
	
	ManagerApi.api_core.preview_success.connect(_on_preview_success)
	ManagerApi.api_core.preview_failed.connect(_on_preview_failed)
	ManagerApi.api_core.redeem_success.connect(_on_redeem_success)
	ManagerApi.api_core.redeem_failed.connect(_on_redeem_failed)
	
func _fill_store():
	#print("rellenar tienda")
	
	# limpiar antes de rellenar
	for child in vboxcontainer.get_children():
		child.queue_free()

	if ManagerConfig.world_config == null:
		var message = Label.new()
		message.add_theme_font_size_override("font_size", 20)
		message.text = "Tienes que estar dentro de una\n historia para poder ver su tienda"
		vboxcontainer.add_child(message)
		return

	var store = ManagerConfig.world_config.store_lsg
	if store == null:
		var message = Label.new()
		message.add_theme_font_size_override("font_size", 20)
		message.text = "No hay tienda en ese mundo"
		vboxcontainer.add_child(message)
		return  
		
	if store.list_store == null:
		var message = Label.new()
		message.add_theme_font_size_override("font_size", 20)
		message.text = "La tienda no tiene contenido"
		vboxcontainer.add_child(message)
		return  

	if store.list_store.size() == 0:
		var message = Label.new()
		message.add_theme_font_size_override("font_size", 20)
		message.text = "La tienda está vacía"
		vboxcontainer.add_child(message)
		return

	var option_item_scene = preload("res://core/LSG/OptionItem.tscn")
	for s_item in store.list_store:
		var option = option_item_scene.instantiate()
		var item_ref = ManagerConfig.world_config.get_item_by_id(s_item.id)
		if item_ref:
			var text_dimension = ""
			if s_item.dimension_id == 2:
				text_dimension = "FÍSICA"
			
			option.text = item_ref.nombre + "\nDimensión: " + text_dimension + "\nCosto: " + str(s_item.cost) \
			+ "\nDescripción: " + item_ref.descripcion
			if item_ref.icono:
				option.icon = item_ref.icono
		vboxcontainer.add_child(option)
		var local_store_item = s_item
		option.pressed.connect(func(): _on_item_pressed(local_store_item, option))
		
		
func _on_item_pressed(s_item, button : Button):
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	var token = ManagerSession.get_token()
	if token == "" or ManagerSession.user_data.is_empty():
		return
	var player_id = ManagerSession.user_data["id_players"]

	if token == "" or player_id == -1:
		var dialog = AcceptDialog.new()
		dialog.dialog_text = "Tu sesión no es válida, inicia sesión nuevamente."
		add_child(dialog)
		dialog.popup_centered()
		return
			
	# Guardar referencia y estilo original
	selected_button = button
	original_style = button.get_theme_stylebox("normal")
	original_hover = button.get_theme_stylebox("hover")
	
	# Tomar el estilo de hover y aplicarlo como normal
	if original_hover:
		button.add_theme_stylebox_override("normal", original_hover)
		
	 # deshabilitar hover
	for child in vboxcontainer.get_children():
		if child is Button and child != button:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Mantener el seleccionado activo
	button.mouse_filter = Control.MOUSE_FILTER_STOP

	# Construir el body con los datos del ítem
	var item_data = {
			"modifiable_mechanic_videogame_id": s_item.modifiable_mechanic_videogame_id,
			"point_dimension_id": s_item.dimension_id,
			"amount": s_item.cost
		}
	current_item = s_item.id	
	ManagerApi.api_core.preview(token, player_id, item_data)
	
func _on_preview_success(data: Dictionary):
	if data.get("can_redeem", false):
		var dialog = ConfirmationDialog.new()
		dialog.title = ""
		dialog.dialog_text = "Tienes puntos suficientes.\n¿Quieres canjear este ítem?"

		# Hacer transparente la ventana exterior
		dialog.transparent_bg = true

		var window_background := StyleBoxFlat.new()
		window_background.bg_color = Color(0, 0, 0, 0)

		dialog.add_theme_stylebox_override(
			"embedded_border",
			window_background
		)

		dialog.add_theme_stylebox_override(
			"embedded_unfocused_border",
			window_background
		)

		# Fondo crema del contenido
		var background := StyleBoxFlat.new()
		background.bg_color = Color("#FEF2E1")
		background.border_color = Color("#A28A72")
		background.set_border_width_all(3)

		background.corner_radius_top_left = 8
		background.corner_radius_top_right = 8
		background.corner_radius_bottom_left = 8
		background.corner_radius_bottom_right = 8

		background.content_margin_left = 20
		background.content_margin_right = 20
		background.content_margin_top = 18
		background.content_margin_bottom = 18

		dialog.add_theme_stylebox_override("panel", background)

		# Texto principal
		var label := dialog.get_label()
		label.add_theme_color_override("font_color", Color("#5F4938"))
		label.add_theme_font_size_override("font_size", 28)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		# Botones
		dialog.get_ok_button().text = "SÍ"
		dialog.get_cancel_button().text = "NO"

		_style_dialog_button(dialog.get_ok_button())
		_style_dialog_button(dialog.get_cancel_button())

		add_child(dialog)
		dialog.popup_centered()

		dialog.confirmed.connect(func(): 
			_redeem_item(data)
			_restore_button_style()
			)
			
		dialog.canceled.connect(func():
			_restore_button_style()
		)

	else:
		var dialog = AcceptDialog.new()
		dialog.dialog_text = "No puedes canjear este ítem."
		add_child(dialog)
		dialog.popup_centered()
		current_item = ""

func _on_preview_failed(error: String):
	var dialog = AcceptDialog.new()
	dialog.dialog_text = "Error en preview: " + error
	add_child(dialog)
	dialog.popup_centered()
	current_item = ""

func _redeem_item(data: Dictionary):
	#print("Canjeando ítem con id:", data["modifiable_mechanic_videogame_id"])
	var token = ManagerSession.get_token()
	if token == "" or ManagerSession.user_data.is_empty():
		return
	var player_id = ManagerSession.user_data["id_players"]
	var item_data = {}
	if ManagerGameSession.current_session_id != -1:
		item_data = {
			"modifiable_mechanic_videogame_id": data["modifiable_mechanic_videogame_id"],
			"point_dimension_id": data["point_dimension_id"],
			"amount": data["required_amount"], # viene del preview
			"metadata": {
				"session_id": ManagerGameSession.current_session_id
			}
		}
	else:
		item_data = {
			"modifiable_mechanic_videogame_id": data["modifiable_mechanic_videogame_id"],
			"point_dimension_id": data["point_dimension_id"],
			"amount": data["required_amount"], # viene del preview
			"metadata": {} # dejo vacio
		}
		
	ManagerApi.api_core.redeem(token, player_id, item_data)

func _on_redeem_success(data: Dictionary):
	#print("Canjeando ítem:", current_item)
	if current_item != "":
		ManagerStack.add_item_stack(current_item)
		ManagerStack.save_stack_only()
		emit_signal("item_redeemed")
		current_item = ""
		
		_show_toast("¡Canje exitoso! Revisa la grilla para recogerlo")

		# enviar al logger la información de gasto
		var spent_amount = data.get("redeemed_amount", 0)
		
		if  ManagerLogger.logger_activate:
			ManagerLogger.log_points(0, spent_amount, 1)

		# refrescar puntos
		var token = ManagerSession.get_token()
		var player_id = ManagerSession.user_data["id_players"]
		ManagerApi.api_core.get_points(token, player_id)

func _on_redeem_failed(error: String):
	_show_toast("Error al canjear: " + error)
		
func _go_back(): # regresar a profile
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	emit_signal("go_back")

func _show_toast(message: String, duration: float = 2.0) -> void:
	var container = PanelContainer.new()
	container.anchor_left = 0.5
	container.anchor_top = 0.9
	container.grow_horizontal = Control.GROW_DIRECTION_BOTH
	container.grow_vertical = Control.GROW_DIRECTION_BOTH
	container.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(container)

	# Fondo negro semitransparente
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color8(0, 0, 0, 106) # "0000006a"
	stylebox.corner_radius_top_left = 8
	stylebox.corner_radius_top_right = 8
	stylebox.corner_radius_bottom_left = 8
	stylebox.corner_radius_bottom_right = 8
	container.add_theme_stylebox_override("panel", stylebox)

	# Texto blanco
	var toast = Label.new()
	toast.text = message
	toast.add_theme_font_size_override("font_size", 28)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD
	toast.modulate = Color(1,1,1,0) # empieza transparente
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(toast)

	# Animación de aparición y desaparición
	var tween = create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.3) # fade in
	tween.tween_interval(duration)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5) # fade out
	tween.finished.connect(func(): container.queue_free())

func _style_dialog_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 24)

	button.add_theme_color_override("font_color", Color("#FEF2E1"))
	button.add_theme_color_override("font_hover_color", Color("#FEF2E1"))
	button.add_theme_color_override("font_pressed_color", Color("#FEF2E1"))
	button.add_theme_color_override("font_focus_color", Color("#FEF2E1"))
	button.add_theme_color_override("font_disabled_color", Color("#FEF2E1"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#A28A72")
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate()
	hover.bg_color = Color("#8E7661")

	var pressed := normal.duplicate()
	pressed.bg_color = Color("#765F4D")

	var disabled := normal.duplicate()
	disabled.bg_color = Color("#BFAE9D")

	var focus := StyleBoxEmpty.new()

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", focus)


func _restore_button_style():
	# Restaurar hover en todos
	for child in vboxcontainer.get_children():
		if child is Button:
			child.mouse_filter = Control.MOUSE_FILTER_STOP
	
	if selected_button and original_style and original_hover:
		selected_button.add_theme_stylebox_override("normal", original_style)
		selected_button.add_theme_stylebox_override("hover", original_hover)
	
	selected_button = null
	original_style = null
	original_hover = null
