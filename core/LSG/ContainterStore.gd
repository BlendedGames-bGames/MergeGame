extends Panel
class_name ContainerStore

signal go_back

@onready var button_goback = $MarginContainer/VBoxContainer3/MarginContainer2/VBoxContainer/ButtonGoback
@onready var vboxcontainer = %VBoxContainerOptionItem

var api_auth: ApiAuth
var api_core: ApiCore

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
	
func _fill_store():
	print("rellenar tienda")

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
		
	# limpiar antes de rellenar
	for child in vboxcontainer.get_children():
		child.queue_free()
		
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
		var current_item = s_item
		option.pressed.connect(func(): _on_item_pressed(current_item))
		
		
func _on_item_pressed(s_item):
	var session = api_auth.load_session_secure()
	var token = session["token"]
	var player_id = session["player_id"]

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

func _on_preview_failed(error: String):
	var dialog = AcceptDialog.new()
	dialog.dialog_text = "Error en preview: " + error
	add_child(dialog)
	dialog.popup_centered()

func _redeem_item(data: Dictionary):
	print("Canjeando ítem con id:", data["modifiable_mechanic_videogame_id"])
	# aquí llamas al endpoint de canje
		
func _go_back(): # regresar a profile
	emit_signal("go_back")
