extends ItemModifier
class_name ItemCooldownReducer

@export var reduction: float = 2.0  # segundos

func apply_to(target: ItemBase):
	if target is ItemGenerator:
		target.cooldown_current = max(0, target.cooldown_current - reduction)

	return [target]
