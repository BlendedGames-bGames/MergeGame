extends ItemModifier
class_name ItemCooldownReducer

const DEFAULT_REDUCTION := 2700.0

@export var reduction: float = DEFAULT_REDUCTION


func apply_to(target: ItemBase) -> Array:
	print(
		">>> apply_to | self: ", get_instance_id(),
		" | self.reduction: ", reduction,
		" | target: ", target.get_instance_id()
	)

	# Aplicación sobre un generador.
	if target is ItemGenerator:
		var now := Time.get_unix_time_from_system()
		var remaining := maxf(
			0.0,
			float(target.cooldown_end_time) - now
		)

		if remaining <= 0.0:
			return [target, self]

		var used := minf(remaining, reduction)

		target.cooldown_end_time = now + (remaining - used)
		reduction -= used

		print(
			"Reducción usada: ", used,
			" | Reducción restante: ", reduction
		)

		if reduction > 0.0:
			return [target, self]

		return [target]

	# Fusión entre reductores.
	if target is ItemCooldownReducer:
		print(
			"Antes de fusionar | self: ", reduction,
			" | target: ", target.reduction
		)

		# La suma queda guardada en self.
		reduction += target.reduction

		print(
			"Después de fusionar | self: ",
			reduction
		)

		# El resultado de la fusión es self.
		return [self]

	return [target]
