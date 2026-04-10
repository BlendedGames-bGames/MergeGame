extends PanelContainer
class_name Inventory

# Señales
signal item_to_grid(item: ItemBase, slot : Slot, bloqueo : bool, is_generated : bool)

# Otras variables
var gridInventory : GridItems
var slots: Array[Slot] = []
var largo: int
var ancho:int
var inv_open : bool = false
var tipo: ManagerGrids.GridType # tipo de grilla MAIN o INVENTORY

# Referencias a nodos
@onready var gridContainer : GridContainer = $VBoxContainer/MarginContainer/GridContainer
@onready var button_cerrar : Button = $VBoxContainer/Panel/MarginContainer/ButtonCerrar
@onready var button_inventory : Button = $"../ButtonInventory"
@onready var inv = $"."
@onready var area = $"../Area"

func _ready():
	# agregar señal
	button_inventory.pressed.connect(_open_inventory)
	button_cerrar.pressed.connect(_closed_inventory)
	button_inventory.add_to_group("inventory_button")
	area.gui_input.connect(_on_overlay_clicked) # señal para conectar cuando se hace click en el area
	
	for child in gridContainer.get_children():
		if child is Slot:
			slots.append(child)
			
	_init_inventory()
	
'''Método para inicializar un inventario'''
func _init_inventory() -> void:
	var dims = Managergrids.get_dimensions(tipo)
	ancho = dims.ancho
	largo = dims.largo
	
	# conectar señales
	for slot in slots:
		if slot is Slot:
			slot.add_to_group("ui_slot_inventory")
			slot.item_to_grid.connect(send_item_to_grid)
	
	# Asegurar estructura mínima
	if gridInventory != null:
		var area = ancho * largo
		if gridInventory.gridItems.size() == 0:
			gridInventory.create_items_array(area)


'''Método que asigna una lista de items'''
func set_grid_items(data: GridItems):
	gridInventory = data
	
'''Método que asigna un tipo a la grilla'''
func set_tipo_grid(data : ManagerGrids.GridType):
	tipo = data
	
'''Método que recibe el item de grid para agregar al inventario'''
func add_item_to_inventory(item: ItemBase) -> void:
	if gridInventory.is_full():
		print("Inventario lleno")
		return
		
	# en inventario solo se encuentra una posición para colocar el item si es que existe, no se elije posición especifica
	var index = gridInventory.get_empty_index() 
	if index == -1:
		return 
	
	gridInventory.add_item(item, index)
	sync_inventory_ui()
	Managergrids.request_save()
	
	return
	
	
'''Método para actualizar según índice'''
func update_slot_inventory_ui(index: int) -> void:
	if index < 0 or index >= slots.size():
		print("Índice fuera de rango: %s" % index)
		return
		
	var slot = slots[index]
	var item = gridInventory.get_item_by_index(index)

	if item != null:
		slot.set_slot(item)
	else:
		slot.empty_slot()
	
'''Método para sincronizar datos'''
func sync_inventory_ui():
	for i in range(slots.size()):
		update_slot_inventory_ui(i)
				
'''Método para enviar item a la grilla'''
func send_item_to_grid(item: ItemBase) -> void:
	var index_temp = item.get_item_slot_index()
	delete_item_to_inventory(index_temp)
	emit_signal("item_to_grid", item, null, false, false)
	Managergrids.request_save()
	
'''Método para eliminar un item'''
func delete_item_to_inventory(slot_index: int) -> void:
	gridInventory.delete_item(slot_index)
	update_slot_inventory_ui(slot_index)
	Managergrids.request_save()

'''Método para cerrar inventario'''
func _closed_inventory():
	inv.visible = false
	inv_open = false
	area.visible = false

'''Método para abrir el inventario'''
func _open_inventory():
	if not inv_open:
		inv.visible = true
		area.visible = true
	else:
		inv.visible = false
		area.visible = false
		
	inv_open = !inv_open

func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_inventory()
