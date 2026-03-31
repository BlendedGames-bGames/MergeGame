extends Node2D
class_name UIBoard

# Referencias a nodos
@onready var canvaslayer : CanvasLayer = $CanvasLayer
@onready var board: Grid = $CanvasLayer/Grid
@onready var itemdata : ItemData = $CanvasLayer/BottomBar/ItemData
@onready var topbar  = $CanvasLayer/TopBar
@onready var contentscrollview : ContentScrollView = $CanvasLayer/ContentScrollView
@onready var storage = $CanvasLayer/BottomBar/Storage
@onready var button_world : Button = $CanvasLayer/BottomBar/World

func _ready() -> void:
	
	var resoucesdata = topbar.get_node("ResourcesData")
	var inv = storage.get_node("Inventory")

	# 1Cargar mundo (configuración base)
	Managergrids.load_world("res://World/Worlds/world_1.tres")
	
	# Cargar save si existe
	Managergrids.load_game()
	
	# Esperar un frame para evitar problemas de orden
	await get_tree().process_frame
	
	# Obtener la instancia REAL de la grid
	var tipo = ManagerGrids.GridType.MAIN
	var grid_data = Managergrids.get_grid(ManagerGrids.GridType.MAIN)
	
	# Pasársela al Grid
	board.set_tipo_grid(tipo)
	board.set_grid_items(grid_data)
	
	# Poblar SOLO si está vacío
	await Managergrids.populate_grid_from_config(ManagerGrids.GridType.MAIN)
	
	# Sincronizar UI
	_refresh_ui()
	
	contentscrollview.load_task()
	
	# conectar señales
	button_world.pressed.connect(button_to_world)
	
	board.item_selected.connect(itemdata.show_item)
	itemdata.item_sold.connect(board.delete_item_to_grid)
	itemdata.update_label_coin.connect(resoucesdata._update_label_coin)
	
	contentscrollview.task_complete.connect(resoucesdata._update_label_coin)
	contentscrollview.remove_task_items_to_grid.connect(board.delete_item_to_grid)
	
	board.grid_updated.connect(contentscrollview._on_grid_updated)
	itemdata.grid_updated.connect(contentscrollview._on_grid_updated)
	
	board.stack_complete.connect(contentscrollview.change_icon_stack)
	contentscrollview.add_element_to_grid.connect(board.stack_add_item)
	board.update_icon_stack.connect(contentscrollview.update_change_icon)
	
	# refrescar items en ui
	_refresh_ui()
	contentscrollview._on_grid_updated()
	
	Managerstack.add_item_stack("pan3")
	Managerstack.add_item_stack("cafe2")
	
	print("stack antes: ", Managerstack.stack_items)
	
	if not Managerstack.is_stack_empty():
		contentscrollview.update_change_icon()
	
	inv.item_to_grid.connect(board.add_item_to_grid) # enviar item a grilla
	board.item_to_inventory.connect(inv.add_item_to_inventory)
	inv.sync_inventory_ui()
	
func _refresh_ui():
	board.sync_ui()
	
'''Método para ir a world'''
func button_to_world():
	get_tree().change_scene_to_file("res://UI/World/UIWorld.tscn")
	
