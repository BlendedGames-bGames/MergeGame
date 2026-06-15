extends ItemBase
class_name ItemGenerator

@export var items: Array[GeneratorProb] = [] 
@export var uses_max: int
@export var cooldown_max: float
@export var category_chain : Array = []

var uses_current: int = 0
var cooldown_end_time: float = 0.0

func initialize_runtime() -> void:
	update_state_from_time()
	if cooldown_end_time <= 0 and uses_current <= 0:
		uses_current = uses_max

func _now() -> float:
	return Time.get_unix_time_from_system()

func update_state_from_time():
	var now = _now()
	if cooldown_end_time > now + 86400:
		cooldown_end_time = 0
		uses_current = uses_max
		return
	if cooldown_end_time > 0 and now >= cooldown_end_time:
		cooldown_end_time = 0
		uses_current = uses_max

func can_generate() -> bool:
	update_state_from_time()
	return uses_current > 0 and Manageruser.get_total_energy() > 0

func get_remaining_cooldown() -> float:
	update_state_from_time()
	if cooldown_end_time <= 0:
		return 0.0
	return max(0.0, cooldown_end_time - _now())

func generate_item() -> ItemBase:
	update_state_from_time()
	if uses_current <= 0:
		print("En enfriamiento. Tiempo restante:", get_remaining_cooldown())
		return null
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rand_value = rng.randf()
	var cumulative := 0.0
	for gen_item in items:
		cumulative += gen_item.prob
		if rand_value <= cumulative:
			uses_current -= 1
			if uses_current <= 0:
				cooldown_end_time = _now() + cooldown_max
			var item = ManagerConfig.world_config.get_item_by_id(gen_item.id)
			if item == null:
				print("generate_item: id no encontrado en world_config: " + gen_item.id)
				return null
			var new_item = item.duplicate(true)
			if new_item is ItemGenerator:
				new_item.initialize_runtime()
			return new_item
	return null
