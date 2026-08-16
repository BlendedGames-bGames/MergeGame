extends Node
class_name TestLogger

var tests_passed: int = 0
var tests_failed: int = 0


func _ready() -> void:
	print("")
	print("========================================")
	print("       PRUEBAS UNITARIAS LOGGER")
	print("========================================")
	print("")

	# Evitar que el estado de sesión interfiera al comenzar.
	ManagerSession.is_logged_in = false
	ManagerSession.is_running = false

	_test_acumulacion_datos()
	await _test_envio_exitoso()
	await _test_fallo_reintento()
	_test_recuperacion_reinicio()
	await _test_sin_sesion()

	# Restaurar comportamiento normal al finalizar.
	ManagerLogger.post_game_log_override = Callable()
	ManagerSession.is_logged_in = false
	ManagerSession.is_running = false

	print("")
	print("========================================")
	print("       RESULTADO DE LAS PRUEBAS")
	print("========================================")
	print("Correctas: ", tests_passed)
	print("Fallidas:  ", tests_failed)
	print("Total:     ", tests_passed + tests_failed)
	print("========================================")

	if tests_failed == 0:
		print("TODAS LAS PRUEBAS FUERON EXITOSAS")
	else:
		push_error("ALGUNAS PRUEBAS FALLARON")


# ============================================================
# UTILIDADES
# ============================================================

func _reset_runtime_state() -> void:
	ManagerLogger.pending_energy = 0.0
	ManagerLogger.pending_actions = 0
	ManagerLogger.batch_start_energy = 0.0
	ManagerLogger.batch_start_time = ""
	ManagerLogger.last_event_time = ""
	ManagerLogger.current_total_energy = 0.0

	ManagerLogger.total_points_earned = 0
	ManagerLogger.total_points_spent = 0
	ManagerLogger.redemptions_count = 0

	ManagerLogger.post_game_log_override = Callable()


func _remove_save_file() -> void:
	var file_path := "user://save_logger.cfg"

	if FileAccess.file_exists(file_path):
		var dir := DirAccess.open("user://")

		if dir != null:
			var error := dir.remove("save_logger.cfg")
			if error != OK:
				push_error("No se pudo eliminar save_logger.cfg: " + str(error))


func _check(condition: bool, test_name: String) -> void:
	if condition:
		tests_passed += 1
		print("[OK] ", test_name)
	else:
		tests_failed += 1
		push_error("[FALLO] " + test_name)


# ============================================================
# PRUEBA 1
# Acumulación de energía, acciones y puntos
# ============================================================

func _test_acumulacion_datos() -> void:
	print("")
	print(">> PRUEBA 1: Acumulación de datos")

	_remove_save_file()
	_reset_runtime_state()

	ManagerLogger.log_energy_usage(
		10.0,	# energía utilizada
		100.0,	# energía inicial
		90.0	# energía final
	)

	ManagerLogger.log_points(
		5,	# puntos ganados
		2,	# puntos gastados
		1	# redenciones
	)

	_check(
		is_equal_approx(ManagerLogger.pending_energy, 10.0),
		"Energía acumulada correctamente"
	)

	_check(
		ManagerLogger.pending_actions == 1,
		"Cantidad de acciones correcta"
	)

	_check(
		is_equal_approx(ManagerLogger.batch_start_energy, 100.0),
		"Energía inicial almacenada"
	)

	_check(
		is_equal_approx(ManagerLogger.current_total_energy, 90.0),
		"Energía final almacenada"
	)

	_check(
		ManagerLogger.total_points_earned == 5,
		"Puntos ganados almacenados"
	)

	_check(
		ManagerLogger.total_points_spent == 2,
		"Puntos gastados almacenados"
	)

	_check(
		ManagerLogger.redemptions_count == 1,
		"Redenciones almacenadas"
	)


# ============================================================
# PRUEBA 2
# Un HTTP 201 debe limpiar los datos pendientes
# ============================================================

func _test_envio_exitoso() -> void:
	print("")
	print(">> PRUEBA 2: Envío exitoso")

	_remove_save_file()
	_reset_runtime_state()

	ManagerSession.is_logged_in = true
	ManagerSession.is_running = true

	# Simular respuesta HTTP 201.
	ManagerLogger.post_game_log_override = func(payload, token):
		return _fake_http_request(201)

	ManagerLogger.log_energy_usage(
		10.0,
		100.0,
		90.0
	)

	ManagerLogger.log_points(
		5,
		2,
		1
	)

	await ManagerLogger._send_energy_log()

	_check(
		is_equal_approx(ManagerLogger.pending_energy, 0.0),
		"HTTP 201 limpia energía pendiente"
	)

	_check(
		ManagerLogger.pending_actions == 0,
		"HTTP 201 limpia acciones pendientes"
	)

	_check(
		ManagerLogger.total_points_earned == 0,
		"HTTP 201 limpia puntos ganados"
	)

	_check(
		ManagerLogger.total_points_spent == 0,
		"HTTP 201 limpia puntos gastados"
	)

	_check(
		ManagerLogger.redemptions_count == 0,
		"HTTP 201 limpia redenciones"
	)

	ManagerLogger.post_game_log_override = Callable()


# ============================================================
# PRUEBA 3
# Un HTTP 500 NO debe borrar los datos
# ============================================================

func _test_fallo_reintento() -> void:
	print("")
	print(">> PRUEBA 3: Fallo y conservación para reintento")

	_remove_save_file()
	_reset_runtime_state()

	ManagerSession.is_logged_in = true
	ManagerSession.is_running = true

	# Simular error HTTP 500.
	ManagerLogger.post_game_log_override = func(payload, token):
		return _fake_http_request(500)

	ManagerLogger.log_energy_usage(
		5.0,
		90.0,
		85.0
	)

	ManagerLogger.log_points(
		0,
		3,
		0
	)

	await ManagerLogger._send_energy_log()

	_check(
		is_equal_approx(ManagerLogger.pending_energy, 5.0),
		"HTTP 500 conserva energía pendiente"
	)

	_check(
		ManagerLogger.pending_actions == 1,
		"HTTP 500 conserva acciones pendientes"
	)

	_check(
		ManagerLogger.total_points_spent == 3,
		"HTTP 500 conserva puntos pendientes"
	)

	ManagerLogger.post_game_log_override = Callable()


# ============================================================
# PRUEBA 4
# Los datos pendientes sobreviven a un reinicio simulado
# ============================================================

func _test_recuperacion_reinicio() -> void:
	print("")
	print(">> PRUEBA 4: Recuperación tras reinicio")

	_remove_save_file()
	_reset_runtime_state()

	ManagerLogger.log_energy_usage(
		7.5,
		80.0,
		72.5
	)

	ManagerLogger.log_points(
		4,
		2,
		1
	)

	# Asegurar que los datos están guardados.
	ManagerLogger.update_save_file()

	# Simular pérdida de las variables en memoria.
	# IMPORTANTE: no llamar update_save_file() después de esta limpieza.
	ManagerLogger.pending_energy = 0.0
	ManagerLogger.pending_actions = 0
	ManagerLogger.batch_start_energy = 0.0
	ManagerLogger.batch_start_time = ""

	ManagerLogger.total_points_earned = 0
	ManagerLogger.total_points_spent = 0
	ManagerLogger.redemptions_count = 0

	# Recuperar desde save_logger.cfg.
	ManagerLogger.load_save_data()

	_check(
		is_equal_approx(ManagerLogger.pending_energy, 7.5),
		"Recupera energía pendiente"
	)

	_check(
		ManagerLogger.pending_actions == 1,
		"Recupera cantidad de acciones"
	)

	_check(
		is_equal_approx(ManagerLogger.batch_start_energy, 80.0),
		"Recupera energía inicial"
	)

	_check(
		ManagerLogger.total_points_earned == 4,
		"Recupera puntos ganados"
	)

	_check(
		ManagerLogger.total_points_spent == 2,
		"Recupera puntos gastados"
	)

	_check(
		ManagerLogger.redemptions_count == 1,
		"Recupera redenciones"
	)


# ============================================================
# PRUEBA 5
# Sin sesión activa no debe enviarse ni eliminarse información
# ============================================================

func _test_sin_sesion() -> void:
	print("")
	print(">> PRUEBA 5: Logger sin sesión activa")

	_remove_save_file()
	_reset_runtime_state()

	ManagerLogger.log_energy_usage(
		6.0,
		70.0,
		64.0
	)

	ManagerLogger.log_points(
		0,
		2,
		0
	)

	var energy_before := ManagerLogger.pending_energy
	var actions_before := ManagerLogger.pending_actions
	var points_before := ManagerLogger.total_points_spent

	ManagerSession.is_logged_in = false
	ManagerSession.is_running = false

	await ManagerLogger._send_energy_log()

	_check(
		is_equal_approx(
			ManagerLogger.pending_energy,
			energy_before
		),
		"Sin sesión mantiene energía pendiente"
	)

	_check(
		ManagerLogger.pending_actions == actions_before,
		"Sin sesión mantiene acciones pendientes"
	)

	_check(
		ManagerLogger.total_points_spent == points_before,
		"Sin sesión mantiene puntos pendientes"
	)


# ============================================================
# HTTP FALSO
# ============================================================

func _fake_http_request(code: int) -> HTTPRequest:
	var http_request := HTTPRequest.new()
	add_child(http_request)

	# Se ejecuta después para permitir que _send_energy_log()
	# alcance: await http_request.request_completed
	var emit_response := func():
		if not is_instance_valid(http_request):
			return

		http_request.request_completed.emit(
			HTTPRequest.RESULT_SUCCESS,
			code,
			PackedStringArray(),
			PackedByteArray()
		)

		http_request.queue_free()

	emit_response.call_deferred()

	return http_request
