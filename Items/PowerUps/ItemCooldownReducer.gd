extends ItemModifier
class_name ItemCooldownReducer

@export var reduction: float = 2700.0  # 45 minutos

func apply_to(target: ItemBase) -> Array:
	print(">>> apply_to llamado con target:", target)

	if target is ItemGenerator:
		var now = Time.get_unix_time_from_system()
		var remaining = target.cooldown_end_time - now

		# Caso 1: Generador sin cooldown
		if remaining <= 0:
			print("Caso 1: Generador sin cooldown. remaining =", remaining, " | reduction =", reduction)
			return [target, self]

		# Caso 2: Generador con cooldown activo
		print("Caso 2: Generador con cooldown activo. remaining =", remaining, " | reduction =", reduction)

		var new_remaining = max(0.0, remaining - reduction)
		var used = remaining - new_remaining
		reduction -= used

		target.cooldown_end_time = now + new_remaining

		print("Original remaining =", remaining, " | Nuevo remaining =", new_remaining, " | Usado =", used, " | reduction restante =", reduction)

		if reduction > 0:
			print("Aún queda tiempo sobrante en el reductor. Se mantiene.")
			return [target, self]
		else:
			print("El reductor se consumió completamente. Desaparece.")
			return [target]

	# Caso 3: Fusión con otro cooldown
	if target is ItemCooldownReducer:
		print("Caso 3: Fusión con otro cooldown. target.reduction =", target.reduction, " | self.reduction =", reduction)
		target.reduction += reduction
		reduction = 0
		print("Después de fusionar: target.reduction =", target.reduction, " | self.reduction =", reduction)
		return [target]

	# Caso 4: cualquier otro tipo de item
	print("Caso 4: Target no es generador ni cooldown. Se devuelve intacto.")
	return [target]
