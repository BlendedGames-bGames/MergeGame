extends PanelContainer
class_name Inventory

# Señales
signal item_to_grid(
	item: ItemBase,
	slot: Slot,
	bloqueo: bool,
	is_generated: bool,
	from_inventory: bool
)

# Otras variables
var gridInventory: GridItems
var slots: Array[Slot] = []
var largo: int
var ancho: int
var inv_open: bool = false
var tipo: ManagerGrids.GridType # tipo de grilla MAIN o INVENTORY

# Referencias a nodos
@onready var gridContainer: GridContainer = $VBoxContainer/MarginContainer/GridContainer
@onready var button_cerrar: Button = $VBoxContainer/Panel/MarginContainer/ButtonCerrar
@onready var inv = self

func _ready():
	button_cerrar.pressed.connect(_closed_inventory)

	for child in gridContainer.get_children():
		if child is Slot:
			slots.append(child)

	_init_inventory()

'''Método para inicializar un inventario'''
func _init_inventory() -> void:
	# conectar señales
	for slot in slots:
		if slot is Slot:
			slot.add_to_group("ui_slot_inventory")
			slot.item_to_grid.connect(send_item_to_grid)

	# Asegurar estructura mínima
	if gridInventory != null:
		var dims = ManagerGrids.get_dimensions(tipo)
		var area = dims["ancho"] * dims["largo"]

		if gridInventory.gridItems.size() == 0:
			gridInventory.create_items_array(area)

'''Método que asigna una lista de items'''
func set_grid_items(data: GridItems):
	gridInventory = data

'''Método que asigna un tipo a la grilla'''
func set_tipo_grid(data: ManagerGrids.GridType):
	tipo = data

'''Método que recibe el item de grid para agregar al inventario'''
func add_item_to_inventory(item: ItemBase) -> void:
	if item == null:
		return

	if gridInventory.is_full():
		#print("Inventario lleno")
		
		if inv_open:
			_show_toast("El inventario está lleno")
			
		# El item provenía originalmente de Grid.
		# Se devuelve indicando que NO es un movimiento iniciado
		# desde el inventario.
		emit_signal("item_to_grid", item, null, false, false, false)
		return

	var index := gridInventory.get_empty_index()

	if index == -1:
		if inv_open:
			_show_toast("El inventario está lleno")
		emit_signal("item_to_grid", item, null, false, false, false)
		return

	# Si por algún motivo GridItems rechaza el item,
	# también se devuelve a Grid.
	if not gridInventory.add_item(item, index):
		emit_signal("item_to_grid", item, null, false, false, false)
		return

	sync_inventory_ui()
	ManagerGrids.request_save()
	ManagerAudio.play_sfx(preload(
					"res://assets/sound/sfx/freesound_community-golpe-corto-y-suave-44138.ogg"
				),
				-2
			)


'''Método para actualizar según índice'''
func update_slot_inventory_ui(index: int) -> void:
	if index < 0 or index >= slots.size():
		print("Índice fuera de rango: %s" % index)
		return

	var slot = slots[index]
	var item = gridInventory.get_item_by_index(index)

	if item != null:
		slot.set_slot(item)

		if item is ItemGenerator or item is LimitedGenerator:
			slot.glow_overlay.visible = false
			slot.glow_overlay.texture = null
	else:
		slot.empty_slot()


'''Método para sincronizar datos'''
func sync_inventory_ui() -> void:
	for i in range(slots.size()):
		update_slot_inventory_ui(i)


'''Método para enviar item a la grilla'''
func send_item_to_grid(item: ItemBase) -> void:
	if item == null:
		return

	var index := _find_item_slot_index(item)

	if index == -1:
		print("El item no se encuentra en el inventario")
		return

	# Solo se envía a Grid si realmente fue eliminado
	# del inventario.
	if not delete_item_to_inventory(index):
		print("No se pudo eliminar el item del inventario")
		return

	# true indica que este movimiento sí fue iniciado
	# desde el inventario.
	emit_signal("item_to_grid", item, null, false, false, true)


'''Método para obtener el índice real de un item en el inventario'''
func _find_item_slot_index(item: ItemBase) -> int:
	for i in range(slots.size()):
		if slots[i].get_slot_item() == item:
			return i

	return -1

'''Método para eliminar un item'''
func delete_item_to_inventory(slot_index: int) -> bool:
	if not gridInventory.delete_item(slot_index):
		return false

	update_slot_inventory_ui(slot_index)
	ManagerGrids.request_save()

	return true

'''Método para cerrar inventario'''
func _closed_inventory():
	inv.visible = false
	inv_open = false

'''Método para abrir el inventario'''
func _open_inventory():
	if not inv_open:
		inv.visible = true
	else:
		inv.visible = false

	inv_open = !inv_open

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
