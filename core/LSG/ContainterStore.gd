extends PanelContainer
class_name ContainerStore

signal go_back
signal item_redeemed() # para actualizar el icono si se canjea en board

@onready var button_goback = $MarginContainer/VBoxContainer3/MarginContainer2/VBoxContainer/ButtonGoback
@onready var vboxcontainer = %VBoxContainerOptionItem

var api_auth: ApiAuth
var api_core: ApiCore

var current_item : String = ""# id del item

func _ready() -> void:
	print("Entra a container store")
	# traer la tienda de ese mundo
	if not get_parent().open_store.is_connected(_fill_store):
		get_parent().open_store.connect(_fill_store)
	button_goback.pressed.connect(_go_back)
	api_auth = ApiAuth.new()
	api_core = ApiCore.new()
	add_child(api_core)
	add_child(api_auth)
	api_core.preview_success.connect(_on_preview_success)
	api_core.preview_failed.connect(_on_preview_failed)
	api_core.redeem_success.connect(_on_redeem_success)
	api_core.redeem_failed.connect(_on_redeem_failed)
	
func _fill_store():
	print("rellenar tienda")
	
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
			option.text = item_ref.nombre + "\nDimensión: " + str(s_item.dimension_id) + "\nCosto: " + str(s_item.cost)
			if item_ref.icono:
				option.icon = item_ref.icono
		vboxcontainer.add_child(option)
		var local_store_item = s_item
		option.pressed.connect(func(): _on_item_pressed(local_store_item))
		
		
func _on_item_pressed(s_item):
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

	# Construir el body con los datos del ítem
	var item_data = {
			"modifiable_mechanic_videogame_id": s_item.modifiable_mechanic_videogame_id,
			"point_dimension_id": s_item.dimension_id,
			"amount": s_item.cost
		}
	current_item = s_item.id	
	api_core.preview(token, player_id, item_data)

	
func _on_preview_success(data: Dictionary):
	print(data)

	if data.get("can_redeem", false):
		var dialog = ConfirmationDialog.new()
		dialog.dialog_text = "Puedes canjear este ítem.\n¿Desea canjear?"
		dialog.get_ok_button().text = "Sí"
		dialog.get_cancel_button().text = "No"
		add_child(dialog)
		dialog.popup_centered()
		dialog.confirmed.connect(func(): _redeem_item(data))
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
	print("Canjeando ítem con id:", data["modifiable_mechanic_videogame_id"])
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
		
	api_core.redeem(token, player_id, item_data)

func _on_redeem_success(data: Dictionary):
	print("Canjeando ítem:", current_item)
	if current_item != "":
		ManagerStack.add_item_stack(current_item)
		ManagerGrids.save_game()
		emit_signal("item_redeemed")
		current_item = ""

		# actualizar métricas de sesión
		var spent_amount = data.get("redeemed_amount", 0)
		Manageruser.total_points_spent += spent_amount
		Manageruser.redemptions_count += 1

		# refrescar puntos
		var token = ManagerSession.get_token()
		var player_id = ManagerSession.user_data["id_players"]
		api_core.get_points(token, player_id)


func _on_redeem_failed(error: String):
	var dialog = AcceptDialog.new()
	dialog.dialog_text = "Error al canjear: " + error
	add_child(dialog)
	dialog.popup_centered()
		
func _go_back(): # regresar a profile
	emit_signal("go_back")
