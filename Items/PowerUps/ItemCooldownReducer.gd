extends ItemModifier
class_name ItemCooldownReducer

@export var reduction: float = 10.0  # segundos

func apply_to(target: ItemBase):
	if target is ItemGenerator and target.cooldown_end_time > 0:
		target.cooldown_end_time = max(0.0, target.cooldown_end_time - reduction)
	
	return [target]
