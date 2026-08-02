extends Resource
class_name GridItems

# representa el inventario de item's que tiene una grilla
'''
Atributos base de una lista de items
array_items: lista de item's
limite: largo máximo de item's en el inventario, limite = ancho x largo
'''
var array_items : Array;
var limite : int;

'''Método para inicializar el array'''
func create_items_array(limit: int) -> void:
	self.limite = limit
	array_items.resize(limit)
	for i in range(limit):
		array_items[i] = null
		
'''Método para verificar si la grilla esta llena'''
func is_full() -> bool:
	return not array_items.has(null)
	
'''Método para verificar si la lista esta vacia'''
func _is_grid_empty() -> bool:
	for item in array_items:
		if item != null:
			return false
	return true

'''Método para traer limite'''
func get_limite() -> int:
	return limite

'''Método para traer la lista'''
func get_griditems() -> Array:
	return array_items
	
'''Método para encontrar y traer un item de la lista según posición en la grilla'''
func get_item_by_index(index: int) -> ItemBase:
	if index < 0 or index >= limite:
		return null
	return array_items[index]
	
'''Método para traer item según ID'''
func get_item_by_id(id : String):
	for item in array_items:
		if item != null and item.get_item_id() == id and not item.get_item_bloqueado():
			return item
	return null
	
'''Método para asignar un item a una posición de la grilla'''
func set_item_array(index: int, item : ItemBase):
	array_items[index] = item
	if item != null: # asigno al item la posición si no es vacio
		item.set_item_slot_index(index)
		
'''Método para añadir un item a la lista, esto solo para posiciones vacias'''
func add_item(item: ItemBase, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= limite:
		print("add_item: índice inválido")
		return false
		
	if array_items[slot_index] != null:
		print("set_item_griditems: slot ocupado en índice", slot_index)
		return false
		
	# si se logro asignar bien el item en el array
	set_item_array(slot_index, item)
	return true
	
'''Método para eliminar un item de la lista'''
func delete_item(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= limite:
		return false
		
	if array_items[slot_index] == null:
		return false
	
	set_item_array(slot_index, null)
	return true

'''Método para encontrar posición vacia'''
func get_empty_index() -> int:
	return array_items.find(null)
	
'''Método para resolver las posiciones norte-sur-este-oeste de un slot, con items de bloqueo completo, esto
para desbloquear slot con bloqueos completos'''
func desbloquear_bloqueos_completos(index: int) -> Array:
	if index == -1:
		return []
		
	var dims = ManagerGrids.get_dimensions(ManagerGrids.GridType.MAIN)
	var ancho = dims["ancho"]
	
	# vecinos posibles
	var vecinos = []
	var norte = index - ancho
	if norte >= 0:
		vecinos.append(norte)
	var sur = index + ancho
	if sur < limite:
		vecinos.append(sur)
	if index % ancho != 0 and index - 1 >= 0: #este
		vecinos.append(index - 1)
	if (index + 1) % ancho != 0 and index + 1 < limite:
		vecinos.append(index + 1)
		
	var update = []
	# desbloquear vecinos
	for v in vecinos:
		var item = array_items[v]
		if item != null:
			if item.get_item_bloqueado_completo():
				item.set_item_bloqueado_completo(false)
				update.append(v)
	return update # las posiciones que hay que actualizar en ui
			
	
'''Método para preparar información de los items del arrat'''
func serialize() -> Array:
	var data := []
	
	for item in array_items:
		
		if item == null:
			data.append(null)
		else:
			# se guarda la información de su ID y si esta bloqueado
			var item_data := {
				"id": item.get_item_id(),
				"bloqueado": item.get_item_bloqueado(),
				"bloqueado_completo": item.get_item_bloqueado_completo()
			}
			
			if item is ItemGenerator:
				# Se guarda los usos que tiene y su tiempo para terminar el enfriamiento
				item_data["uses_current"] = item.uses_current
				item_data["cooldown_end_time"] = int(item.cooldown_end_time)
				
			if item is LimitedGenerator:
				item_data["uses_current"] = item.uses_current
				
			if item is ItemCooldownReducer:
				item_data["reduction"] = item.reduction
				
			data.append(item_data)	
	return data
	
	
'''Método para resolver la información preparada en serialize'''
func deserialize(data: Array, world: WorldConfig) -> void:
	create_items_array(data.size())
	
	for i in range(data.size()):
		var item_data = data[i]
		
		if item_data == null:
			set_item_array(i, null)
			continue
			
		var id: String = item_data.get("id", "")
		if id == "":
			push_error("deserialize: item sin id en índice " + str(i))
			continue
			
		var base_resource = world.get_item_by_id(id)
		
		if base_resource == null:
			push_error("Item no existe en world: " + id)
			continue
			
		var new_item = base_resource.duplicate(true)
		new_item.set_item_slot_index(i)
		
		if item_data.has("bloqueado"):
			new_item.set_item_bloqueado(item_data["bloqueado"])
			
		if item_data.has("bloqueado_completo"):
			new_item.set_item_bloqueado_completo(item_data["bloqueado_completo"])
			
		if new_item is ItemGenerator:
			if item_data.has("uses_current"):
				new_item.uses_current = item_data["uses_current"]

			if item_data.has("cooldown_end_time"):
				new_item.cooldown_end_time = float(item_data["cooldown_end_time"])
			new_item.initialize_runtime()
			
		if new_item is LimitedGenerator:
			if item_data.has("uses_current"):
				new_item.uses_current = item_data["uses_current"]
			new_item.initialize_runtime()
			
		if new_item is ItemCooldownReducer:
			if item_data.has("reduction"):
				new_item.reduction = item_data["reduction"]
			
		set_item_array(i, new_item)
