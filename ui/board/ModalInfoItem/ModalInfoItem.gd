extends PanelContainer
class_name ModalInfoItem

@onready var grid_items : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer
@onready var grid_items_generated : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer2
@onready var grid_items_generated_for : GridContainer = $VBoxContainer/MarginContainer/VBoxContainer/GridContainer3
@onready var btn_closed_modal : Button = %ButtonClosedModalInfo
@onready var label_name : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelNameItem
@onready var label_level : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelLevelItem
@onready var label_can_generated : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelCanGenerated
@onready var label_can_generated_for : Label = $VBoxContainer/MarginContainer/VBoxContainer/LabelCanGeneratedFor


func _ready() -> void:
	btn_closed_modal.pressed.connect(closed_modal)
	
func open_modal(item: ItemBase)-> void:
	print("ABRIR MODAL")
	var array_items = ManagerGrids.get_items_by_type(item)
	
	# limpiar
	for child in grid_items.get_children():
		child.queue_free()
	for child in grid_items_generated.get_children():
		child.queue_free()
	for child in grid_items_generated_for.get_children():
		child.queue_free()
		
	# Generadores que este item puede producir en caso de ser generador
	if not item.is_item_generator() and not item is LimitedGenerator:
		label_can_generated.visible = false
	else:
		label_can_generated.visible = true
		for gen_prob in item.items:
			var item_temp = ManagerConfig.world_config.get_item_by_id(gen_prob.id)
			if item_temp != null:
				var item_img = TextureRect.new()
				item_img.custom_minimum_size = Vector2(96, 96)
				item_img.texture = item_temp.get_item_icono()
				item_img.stretch_mode = TextureRect.STRETCH_SCALE
				item_img.expand_mode = TextureRect.EXPAND_FIT_WIDTH
				grid_items_generated.add_child(item_img)

	# Items que pueden generar ESTE item
	var found_generators = false
	for other_item in ManagerConfig.world_config.get_all_items():
		if other_item is ItemGenerator or other_item is LimitedGenerator:
			# Revisamos si el tipo del item actual está en las categorías que genera el otro
			if item.tipo in other_item.category_chain:
				found_generators = true
				var gen_img = TextureRect.new()
				gen_img.custom_minimum_size = Vector2(96, 96)
				gen_img.texture = other_item.get_item_icono()
				gen_img.stretch_mode = TextureRect.STRETCH_SCALE
				gen_img.expand_mode = TextureRect.EXPAND_FIT_WIDTH
				grid_items_generated_for.add_child(gen_img)

	label_can_generated_for.visible = found_generators
	
	# Info básica
	label_name.text = item.get_item_nombre()
	label_level.text = "(LV " + str(item.get_item_nivel()) + ")"
	
	# Cadena de evolución
	for it in array_items:
		if it is ItemBase:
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

			container.add_child(item_img)
			grid_items.add_child(container)

	self.visible = true

			
func closed_modal():
	print("CERRAR MODAL")
	self.visible = false
