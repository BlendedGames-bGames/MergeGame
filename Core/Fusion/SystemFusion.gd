extends Node
class_name SystemFusion;

'''
Reglas de fusión (combinación de items o items iguales)
Formato clave: "id_a+id_b"
'''

'''Método para normalizar ids'''
func _normalize_id(id: String) -> String:
	return id.strip_edges().to_lower()

'''
Método que genera una clave única para combinación (A+B)
'''
func _get_fusion_key(item_a: ItemBase, item_b: ItemBase) -> String:
	var key_a = _normalize_id(item_a.get_item_id())
	var key_b = _normalize_id(item_b.get_item_id())
	
	if key_a < key_b:
		print(key_a + "+" + key_b)
		return key_a + "+" + key_b
	else:
		return key_b + "+" + key_a
		print(key_b + "+" + key_a)

'''Método que verifica si se pueden fusionar dos item's'''
func is_fusion(item_a: ItemBase, item_b: ItemBase) -> Dictionary:
	print("is_fusion")
	
	# Primero se revisan las combinaciones de power up's 
	var power_results = _resolver_power_up(item_a, item_b)
	if power_results.size() > 0:
		return {
			"type": "power",
			"items": power_results
		}
	
	# Validación base
	if not item_a.get_item_is_fusion() or not item_b.get_item_is_fusion():
		return {}
	
	# Revisar sistema de fusión
	var key = _get_fusion_key(item_a, item_b)
	var fusion_rules = Managergrids.world_config.get_fusion_rules()
	if fusion_rules.has(key):
		print("FUSIÓN AVANZADA")
		return {
			"type": "fusion",
			"items": [fusion_rules[key]] 
		}	
	
	return {}
	
'''Método que entrega el nivel inferior'''
func get_lower_level(item: ItemBase) -> ItemBase:
	var id_actual = item.get_item_id()  # ej. "cafe3"
	var tipo = id_actual.strip_edges().substr(0, id_actual.length() - 1) # "cafe"
	var nivel = int(id_actual.substr(id_actual.length() - 1, 1)) # 3
	if nivel > 1:
		var lower_id = tipo + str(nivel - 1) # "cafe2" # se reduce un nivel
		return Managergrids.world_config.get_item_by_id(lower_id)
	return null


'''Método para aplicar power up's'''
func _resolver_power_up(item_a: ItemBase, item_b: ItemBase) -> Array:
	
	if item_a is ItemDuplicator:
		return item_a.apply_to(item_b)
	
	if item_b is ItemDuplicator:
		return item_b.apply_to(item_a)
		
	if item_a is ItemDivider:
		return item_a.apply_to(item_b)
		
	if item_b is ItemDivider:
		return item_b.apply_to(item_a)
		
	return []
