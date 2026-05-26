extends Panel
class_name ContainerStore

signal go_back

@onready var button_goback = $MarginContainer/VBoxContainer3/MarginContainer2/VBoxContainer/ButtonGoback
@onready var vboxcontainer = %VBoxContainerOptionItem

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Entra a container store")
	# traer la tienda de ese mundo
	get_parent().connect("open_store", Callable(self, "_fill_store"))
	button_goback.pressed.connect(_go_back)
	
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
		
	
func _go_back(): # regresar a profile
	emit_signal("go_back")
