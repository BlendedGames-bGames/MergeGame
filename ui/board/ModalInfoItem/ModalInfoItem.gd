extends PanelContainer
class_name ModalInfoItem

@onready var grid_items : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer
@onready var grid_items_generated : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer2
@onready var grid_items_generated_for : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer3
@onready var btn_closed_modal : Button = %ButtonClosedModalInfo
@onready var label_name : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelNameItem
@onready var label_level : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelLevelItem
@onready var label_description : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelDescriptionItem
@onready var label_can_generated : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelCanGenerated
@onready var label_can_generated_for : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelCanGeneratedFor


func _ready() -> void:
	btn_closed_modal.pressed.connect(closed_modal)
	
func open_modal(item: ItemBase) -> void:
	var array_items = ManagerGrids.get_items_by_type(item)
	#print("Obteniendo items relacionados al tipo: ", item.tipo, " → ", array_items.size(), " encontrados")

	# limpiar
	#print("Limpiando grids...")
	_clear_grid(grid_items)
	_clear_grid(grid_items_generated)
	_clear_grid(grid_items_generated_for)
		
	# Generadores que este item puede producir en caso de ser generador
	if item is ItemGenerator or item is LimitedGenerator:
		if item.category_chain.size() > 0:
			label_can_generated.visible = true
			#print("El item es generador y tiene category_chain → mostrando label_can_generated")
			for gen_prob in item.items:
				var item_temp = ManagerConfig.world_config.get_item_by_id(gen_prob.id)
				if item_temp != null:
					grid_items_generated.add_child(_make_icon(item_temp.get_item_icono()))
		else:
			label_can_generated.visible = false
			#print("El item es generador pero category_chain está vacío → ocultando label_can_generated")
	else:
		label_can_generated.visible = false
		#print("El item no es generador → ocultando label_can_generated")

	# Items que pueden generar ESTE item
	var found_generators = false
	for other_item in ManagerConfig.world_config.get_all_items():
		if other_item is ItemGenerator or other_item is LimitedGenerator:
			if item.tipo in other_item.category_chain:
				found_generators = true
				#print("Este item puede ser generado por: ", other_item.get_item_nombre())
				grid_items_generated_for.add_child(_make_icon(other_item.get_item_icono()))

	label_can_generated_for.visible = found_generators
	#print("¿Se encontraron generadores para este item? → ", found_generators)

	# Info básica
	label_name.text = item.get_item_nombre() + ". (LV " + str(item.get_item_nivel()) + ")"
	label_description.text = item.get_item_descripcion()
	#print("Seteando nombre: ", label_name.text)
	#print("Seteando descripción: ", label_description.text)
	
	# Cadena de evolución
	for it in array_items:
		if it is ItemBase:
			#print("Agregando item a cadena de evolución: ", it.get_item_nombre(), " (LV ", it.get_item_nivel(), ")")
			var container = MarginContainer.new()
			container.custom_minimum_size = Vector2(96, 96)

			var bg = ColorRect.new()
			bg.color = Color(1, 0.8, 0.2, 1)
			bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
			container.add_child(bg)

			var item_img = TextureRect.new()
			item_img.texture = it.get_item_icono()
			item_img.stretch_mode = TextureRect.STRETCH_SCALE
			item_img.expand_mode = TextureRect.EXPAND_FIT_WIDTH
			item_img.custom_minimum_size = Vector2(96, 96)

			if it.get_item_nivel() == item.get_item_nivel():
				bg.color = Color(0.2, 0.6, 1, 1)
				#print("Item coincide con nivel actual → resaltado en azul")

			container.add_child(item_img)
			grid_items.add_child(container)

	self.visible = true
	#print("Modal abierto y visible")



func _clear_grid(grid: GridContainer) -> void:
	for child in grid.get_children():
		child.queue_free()

func _make_icon(texture: Texture2D) -> TextureRect:
	var img = TextureRect.new()
	img.custom_minimum_size = Vector2(96, 96)
	img.texture = texture
	img.stretch_mode = TextureRect.STRETCH_SCALE
	img.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	return img

			
func closed_modal():
	self.visible = false
