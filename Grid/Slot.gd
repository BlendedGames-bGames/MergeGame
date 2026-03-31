

extends PanelContainer
class_name Slot

# Señales
signal item_add_generator(item: ItemBase, slot : Slot, bloqueo : bool, is_generated : bool)
signal item_clicked(item: ItemBase, slot: Slot) # cuando se clickea un item
signal item_drop(from_slot: Slot, to_slot: Slot)
signal item_to_inventory(item: ItemBase)
signal item_to_grid(item: ItemBase)

# Otras variables
var slot_item : ItemBase; # item del slot

# arrastrar y soltar
var dragging : bool = false # indica si actualmente se está arrastrando un ítem.
var drag_offset : Vector2 = Vector2.ZERO # guarda la diferencia entre la posición del ícono y la posición del mouse en el momento de iniciar el arrastre
var original_icon_pos : Vector2 # posición original del ícono antes de empezar a arrastrarlo.
var dragged_slot : Slot = null # permite saber qué slot inició el arrastre y diferenciarlo del slot destino

# click
var click_start_pos : Vector2 = Vector2.ZERO
var drag_threshold : int = 10  # umbral de arrastre, para diferenciar entre click y arrastres
var is_click : bool = true
var mouse_over_inventory = false

# Referencias a nodos
@onready var icono_item : TextureRect = $ButtonSlot/IconoItem; 
@onready var bloqueo_item : TextureRect = $ButtonSlot/BloqueoItem 
@onready var button : Button = $ButtonSlot
@onready var cooldown_bar : TextureProgressBar = $ButtonSlot/CooldownBar
var icono_bloqueo = ResourceLoader.load("res://Assets/bloqueo.png") as Texture2D

func _ready() -> void:
	# Se añade a un grupo
	add_to_group("ui_slots")
	# iniciar señales para control de puntero
	button.button_down.connect(_on_button_down)
	button.button_up.connect(_on_button_up)
	cooldown_bar.radial_initial_angle = -90.0
	
	
func _process(_delta):
	if dragging:
		
		# Calcula la distancia entre el punto donde se inició el clic
		var dist = click_start_pos.distance_to(get_global_mouse_position())
		
		# Si es un arrastre
		if dist > drag_threshold:
			is_click = false
			
		# Actualiza la posición global del ícono para que siga al puntero
		icono_item.global_position = get_global_mouse_position() + drag_offset
		
	# actualiza el temporizador visual de los generadores
	if slot_item is ItemGenerator:
		update_cooldown_visual()
		
		
		
'''Método que se dispara cuando se presiona'''
func _on_button_down() -> void:
	# Si no hay item en slot no se hace nada
	if self.is_slot_empty():
		return
		
	if bloqueo_item.texture != null:
		return
		
	click_start_pos = get_global_mouse_position() # determina la posición del puntero incial
	is_click = true
	dragging = true
	dragged_slot = self # se asigna el slot desde donde se inicia el arrastre
	original_icon_pos = icono_item.global_position
	drag_offset = icono_item.global_position - get_global_mouse_position()  
	icono_item.z_index = 100 # el icono está sobre z de la grid
	#print("_on_button_down: DRAG START:", name)
	

'''Método que se dispara al soltar el ratón'''
func _on_button_up() -> void:
	if !dragging:
		return

	dragging = false
	icono_item.z_index = 0
	
	if is_click:
		_on_slot_clicked()
		_cancel_drop()
		return
		
	# revisar si lo que está debajo es un inventario
	var mouse_pos = get_global_mouse_position()
	var inv = get_tree().get_nodes_in_group("inventory_button")
	if inv.size() > 0:
		var panel = inv[0]
		if panel is Control and panel.get_global_rect().has_point(mouse_pos):
			mouse_over_inventory = true
		else: 
			mouse_over_inventory = false
	
	if mouse_over_inventory: # vacio referencias y lo mando a Grid
		emit_signal("item_to_inventory", slot_item)
		_cancel_drop()
		return
		
	# revisa si lo que está debajo es un slot
	var target_slot := _get_slot_under_mouse_ui()
	if target_slot == null or target_slot == self:
		_cancel_drop()
		return
	#print("_on_button_up: DROP desde", name, "hacia", target_slot.name)
	
	# Se envia a Grid
	emit_signal("item_drop", self, target_slot)
	_cancel_drop()
	
	
'''Método para cancelar un arrastre, ya sea inválido o exitoso
Restaura la posición original del ícono y limpia la referencia al slot arrastrado'''
func _cancel_drop() -> void:
	_reset_icon_position()
	dragged_slot = null
	
'''Método para cuando se hace un click sobre un item'''
func _on_slot_clicked() -> void:
	# Si no hay item en slot no se hace nada
	if self.is_slot_empty():
		return
	
	emit_signal("item_clicked", slot_item, self)
	
	# Si se hizo click en un slot de inventario se devuelve el item a la grilla
	if self.is_in_group("ui_slot_inventory") and slot_item != null:
		emit_signal("item_to_grid", slot_item)
		pass
			
			
'''Método para obtener el slot que está bajo el puntero. 
Si el puntero se encuentra dentro del área de un UISlot, devuelve ese slot. 
En caso contrario, devuelve null.'''
func _get_slot_under_mouse_ui() -> Slot:
	## Obtiene la posición global del puntero
	var mouse_pos = get_global_mouse_position()
	for slot in get_tree().get_nodes_in_group("ui_slots"): # solo revisa slots
		
		# si la posición está en un slot, lo devuelve
		if slot.get_global_rect().has_point(mouse_pos):
			return slot
			
	return null # quizás en esta función se identifique si debajo esta el botón de inventario
	
'''Método para devolver el icono del item a su posición original'''
func _reset_icon_position() -> void:
	icono_item.global_position = original_icon_pos
	
'''Método para actualizar el dibujo de tiempo de los generadores'''
func update_cooldown_visual():
	#print(cooldown_bar.value)
	if slot_item is ItemGenerator:
		
		var gen : ItemGenerator = slot_item
		gen.update_state_from_time()  # actualizo tiempo
		var remaining = gen.get_remaining_cooldown()
		
		if remaining > 0:
			cooldown_bar.visible = true
			cooldown_bar.value = lerp(cooldown_bar.value, remaining / gen.cooldown_max, 0.2)
		else:
			cooldown_bar.visible = false
			cooldown_bar.value = 0.0
			
	else:
		cooldown_bar.visible = false

	
'''Método que verifica si hay item en el slot'''
func is_slot_empty() -> bool:
	return slot_item == null;
	
func get_slot_item() -> ItemBase:
	return slot_item
	
'''Método para asignar un item a un slot'''
func set_slot(item: ItemBase) -> void:
	slot_item = item
	icono_item.texture = item.get_item_icono();
		
func get_slot_bloqueo() -> Texture2D:
	return self.bloqueo_item.texture	

'''Método para asignar un bloqueo'''
func set_slot_bloqueo() -> void:
	self.bloqueo_item.texture = icono_bloqueo
	
'''Método para eliminar bloqueo'''
func empty_slot_bloqueo() -> void:
	self.bloqueo_item.texture = null
	
'''Método para vaciar un item del slot'''
func empty_slot() -> void:
	if not is_slot_empty():
		icono_item.texture = null
		slot_item = null
	
'''Método que cambia color del slot seleccionado'''
func set_selected(active: bool) -> void:
	if active:
		self.modulate = Color(0.8, 0.8, 1.0) # azul tenue
	else:
		self.modulate = Color(1, 1, 1) # normal
