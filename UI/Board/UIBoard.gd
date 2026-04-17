extends Node2D
class_name UIBoard

# Otras variables
var resourcesdata
var inv
var button_inventory

# Referencias a nodos
@onready var canvaslayer : CanvasLayer = $CanvasLayer
@onready var board: Grid = $CanvasLayer/Grid
@onready var itemdata : ItemData = $CanvasLayer/BottomBar/ItemData
@onready var topbar  = $CanvasLayer/TopBar
@onready var contentscrollview : ContentScrollView = $CanvasLayer/ContentScrollView
@onready var storage = $CanvasLayer/BottomBar/Storage
@onready var button_world : Button = $CanvasLayer/BottomBar/World

func _ready() -> void:
	_init_references()
	_load_world()
	_setup_grids()
	_setup_task()
	_setup_stack()
	_connect_signals()
	
	# señales de botón
	button_world.pressed.connect(button_to_world)
		
		
func _connect_signals():
	# Señales de board con item data
	board.item_selected.connect(itemdata.show_item)
	itemdata.item_sold.connect(board.delete_item_to_grid)
	itemdata.update_label_coin.connect(resourcesdata._update_label_coin)
	
	# Señales de grid e itemdata para contentscrollview
	board.grid_updated.connect(contentscrollview._on_grid_updated)
	itemdata.grid_updated.connect(contentscrollview._on_grid_updated)
	
	
'''Método que busca referencias'''
func _init_references():
	resourcesdata = topbar.get_node("ResourcesData")
	inv = storage.get_node("Inventory")
	button_inventory = storage.get_node("ButtonInventory")
	
'''Método que carga mundo'''
func _load_world():
	Managergrids.load_world(config.current_world_res)
	Managergrids.load_game()
	Manageruser.load_global()
	
'''Método que configura la grilla de MAIN e INVENTORY'''
func _setup_grids() -> void:
	await get_tree().process_frame
	
	# MAIN
	var tipo_main = ManagerGrids.GridType.MAIN
	var grid_main = Managergrids.get_grid(tipo_main)
	
	# INVENTORY
	var tipo_inv = ManagerGrids.GridType.INVENTORY
	var grid_inv = Managergrids.get_grid(tipo_inv)
	
	# Configurar referencias
	board.set_inventory_button(button_inventory)
	board.set_tipo_grid(tipo_main)
	board.set_grid_items(grid_main)
	
	inv.set_tipo_grid(tipo_inv)
	inv.set_grid_items(grid_inv)
	
	# Conectar señales entre grillas
	inv.item_to_grid.connect(board.add_item_to_grid)
	board.item_to_inventory.connect(inv.add_item_to_inventory)
	
	# Poblar SOLO si están vacías
	await Managergrids.populate_grid_from_config(tipo_main)
	await Managergrids.populate_grid_from_config(tipo_inv)
	
	# Sincronizar lo visual
	board.sync_ui()
	inv.sync_inventory_ui()

	
'''Método que configura las tareas'''
func _setup_task():
	await get_tree().process_frame
	contentscrollview.load_task()
	
	# ENERGY NO SE ACTUALIZA BIEN
	resourcesdata._update_energy_label()
	resourcesdata._update_label_coin() 
	resourcesdata._update_label_level()
	
	# Señales de task desde contentscrollview
	contentscrollview.task_complete.connect(resourcesdata._update_label_coin)
	contentscrollview.remove_task_items_to_grid.connect(board.delete_item_to_grid)
	contentscrollview._on_grid_updated()
	
'''Método que configura el stack'''
func _setup_stack():
	print("stack antes: ", Managerstack.stack_items)
	
	if not Managerstack.is_stack_empty():
		contentscrollview.update_change_icon()
	else:
		Managerstack.add_item_stack("pan3") # esto es de prueba
		Managerstack.add_item_stack("cafe2")
		Managerstack.add_item_stack("cafe1")
		contentscrollview.update_change_icon()
		
	# Señales de grid a stack y de stack a contentscrollview
	board.stack_complete.connect(contentscrollview.change_icon_stack)
	contentscrollview.add_element_to_grid.connect(board.stack_add_item)
	board.update_icon_stack.connect(contentscrollview.update_change_icon)
	
'''Método para ir a world'''
func button_to_world():
	get_tree().change_scene_to_file("res://UI/Scene/UIScene.tscn")
	
