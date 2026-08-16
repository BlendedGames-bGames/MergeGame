extends Node
## ManagerBenchmark reproducible para Godot 4.
##
## Registra dos clases de acciones:
## - "drop": move, fusion o swap.
## - "generate": generador usado, ítem producido y slot resultante.
##
## Durante el replay, las generaciones NO vuelven a decidir qué ítem sale:
## Grid.benchmark_replay_generate() consume el uso real del generador,
## pero coloca el ítem exacto guardado en el JSON.

signal recording_started
signal recording_finished(path: String)
signal iteration_started(iteration: int)
signal iteration_finished(iteration: int, valid: bool)
signal benchmark_finished(path: String)
signal benchmark_failed(message: String)

enum Mode {
	OFF,
	RECORDING,
	REPLAYING
}

const TARGET_WORLD_ID := 2

const BENCHMARK_DIRECTORY := "user://benchmark"
const SCENARIO_DIRECTORY := "user://benchmark/scenarios"
const RESULT_DIRECTORY := "user://benchmark/results"

const SCENARIO_NAME := "prueba_world2test_prueba_tactil"
const SCENARIO_PATH := SCENARIO_DIRECTORY + "/" + SCENARIO_NAME + ".json"
const METRICS_PATH := RESULT_DIRECTORY + "/ANDROID_bateria_metricas_grid_normal.csv"

const SCENARIO_VERSION := 2
'''
const RECORD_DURATION_SECONDS := 600.0
const RECORD_DURATION_MS := 600_000
const TOTAL_ITERATIONS := 10
const WARMUP_SECONDS := 10.0
const REST_SECONDS := 180.0
const SAMPLE_INTERVAL_SECONDS := 1.0
'''
const RECORD_DURATION_SECONDS := 120.0
const RECORD_DURATION_MS := 120_000
const TOTAL_ITERATIONS := 20
const WARMUP_SECONDS := 5.0
const REST_SECONDS := 60.0
const SAMPLE_INTERVAL_SECONDS := 1.0


const BENCHMARK_SEED := 123456

const CLOSE_AFTER_RECORDING := true
const CLOSE_AFTER_BENCHMARK := false

const BYTES_TO_MB := 1.0 / 1048576.0
const UNAVAILABLE_VALUE := -1.0

var mode: Mode = Mode.OFF
var benchmark_active := false
var _suppress_game_save := false

var _active_grid: Grid = null
var _active_scenario: Dictionary = {}

var _current_iteration := 0
var _current_action_index := -1

var _recording_start_ms := 0
var _recorded_actions: Array[Dictionary] = []
var _recording_timer: SceneTreeTimer = null

var _replay_start_ms := 0

# Métricas.
var _measuring := false
var _measurement_start_ms := 0
var _sample_elapsed_seconds := 0.0
var _sample_frame_count := 0
var _sample_cpu_ms_sum := 0.0
var _metric_rows: Array[PackedFloat64Array] = []

# Android.
var _android_runtime = null
var _android_battery_manager = null
var _android_battery_class = null
var _android_debug_class = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_directories()
	_initialize_android_metrics()

func _process(delta: float) -> void:
	if _measuring:
		_collect_metric_frame(delta)

# Board debe llamar este método cuando la Grid ya tenga sus slots.
func on_board_ready(grid: Grid) -> void:
	if grid == null:
		push_error("ManagerBenchmark recibió una Grid nula")
		return

	if ManagerConfig.get_id_world() != TARGET_WORLD_ID:
		return

	if benchmark_active:
		return

	_active_grid = grid
	benchmark_active = true
	_suppress_game_save = true
	print("Entrar a start_automatic_flow")
	call_deferred("_start_automatic_flow")

func _start_automatic_flow() -> void:
	var reset_ok := await _reset_runtime_state()
	if not reset_ok:
		_fail_benchmark("No se pudo preparar el estado inicial")
		return

	if not FileAccess.file_exists(SCENARIO_PATH):
		print("No existe escenario. Comenzando grabación.")
		_start_recording()
		return

	print("Escenario encontrado. Iniciando iteraciones.")
	_active_scenario = _read_json(SCENARIO_PATH)

	var validation := _validate_scenario(_active_scenario)
	if not bool(validation.get("valid", false)):
		_fail_benchmark(
			"El escenario JSON es inválido: %s"
			% String(validation.get("error", "sin detalle"))
		)
		return

	await _run_all_iterations()

func _reset_runtime_state() -> bool:
	_cancel_pending_game_save()
	seed(BENCHMARK_SEED)

	if not ManagerConfig.select_loaded_world(TARGET_WORLD_ID):
		push_error("No se pudo seleccionar World2")
		return false

	Manageruser.reset_global_to_default()

	if not ManagerGrids.reset_grids_from_config():
		push_error("No se pudieron reconstruir las grillas")
		return false

	if _active_grid == null:
		push_error("No existe una Grid activa")
		return false

	_active_grid.set_grid_items(
		ManagerGrids.get_grid(ManagerGrids.GridType.MAIN)
	)

	if _active_grid.has_method("reset_for_benchmark"):
		_active_grid.reset_for_benchmark()
	else:
		_active_grid.sync_ui()

	await get_tree().process_frame
	await get_tree().process_frame

	print(
		"Estado reiniciado | iteración: ",
		_current_iteration,
		" | energía: ",
		Manageruser.energy_base + Manageruser.energy_bonus
	)
	return true

# ================================================================
# GRABACIÓN
# ================================================================

func _start_recording() -> void:
	if mode != Mode.OFF:
		return

	mode = Mode.RECORDING
	_recorded_actions.clear()
	_recording_start_ms = Time.get_ticks_msec()

	print("Grabación iniciada durante ", RECORD_DURATION_SECONDS, " segundos")
	recording_started.emit()

	_recording_timer = get_tree().create_timer(
		RECORD_DURATION_SECONDS,
		true,
		false,
		true
	)
	_recording_timer.timeout.connect(_stop_recording, CONNECT_ONE_SHOT)

# Registra move, fusion o swap.
# Los ID deben representar el estado ANTERIOR al drop.
func record_grid_action(
	from_slot: int,
	to_slot: int,
	action_type: String,
	duration_ms: int,
	response_ms: float,
	from_item_id: String,
	to_item_id: String
) -> void:
	if mode != Mode.RECORDING:
		return

	if action_type not in ["move", "fusion", "swap"]:
		return

	if from_slot < 0 or to_slot < 0 or from_slot == to_slot:
		return

	var elapsed_ms := _get_recording_elapsed_ms()

	var normalized_duration: int = max(duration_ms, 1)
	var normalized_response: float = max(response_ms, 0.0)

	# Como ahora se registra DESPUÉS de procesar la acción,
	# se resta también response_ms para conservar el instante
	# original en que comenzó el arrastre.
	var action_start_ms : int = max(
		int(
			round(
				float(elapsed_ms)
				- normalized_response
				- float(normalized_duration)
			)
		),
		0
	)

	if action_start_ms > RECORD_DURATION_MS:
		return

	_recorded_actions.append({
		"kind": "drop",
		"start_time_ms": action_start_ms,
		"duration_ms": normalized_duration,

		# Solo para análisis de rendimiento.
		"response_ms": normalized_response,

		"from_slot": from_slot,
		"to_slot": to_slot,
		"expected_result": action_type,
		"from_item_id": from_item_id,
		"to_item_id": to_item_id
	})

# Se llama después de que una generación real terminó correctamente.
func record_generator_action(
	generator_slot: int,
	generator_item_id: String,
	generated_item_id: String,
	target_slot: int,
	replaced_generator: bool
) -> void:
	if mode != Mode.RECORDING:
		return
	if generator_slot < 0 or target_slot < 0:
		return
	if generator_item_id.is_empty() or generated_item_id.is_empty():
		return

	var elapsed_ms := _get_recording_elapsed_ms()
	if elapsed_ms > RECORD_DURATION_MS:
		return

	_recorded_actions.append({
		"kind": "generate",
		"start_time_ms": elapsed_ms,
		"generator_slot": generator_slot,
		"generator_item_id": generator_item_id,
		"generated_item_id": generated_item_id,
		"target_slot": target_slot,
		"replaced_generator": replaced_generator
	})

func _get_recording_elapsed_ms() -> int:
	return int(Time.get_ticks_msec() - _recording_start_ms)

func _stop_recording() -> void:
	if mode != Mode.RECORDING:
		return

	mode = Mode.OFF
	_recording_timer = null

	if _recorded_actions.is_empty():
		_fail_benchmark("No se registraron acciones durante el minuto")
		return

	var scenario := {
		"version": SCENARIO_VERSION,
		"name": SCENARIO_NAME,
		"world_id": TARGET_WORLD_ID,
		"duration_ms": RECORD_DURATION_MS,
		"action_count": _recorded_actions.size(),
		"actions": _recorded_actions.duplicate(true)
	}

	if not _write_json(SCENARIO_PATH, scenario):
		_fail_benchmark("No se pudo guardar el escenario")
		return

	print("Grabación terminada. Acciones: ", _recorded_actions.size())
	print("Escenario guardado en: ", SCENARIO_PATH)
	recording_finished.emit(SCENARIO_PATH)

	if CLOSE_AFTER_RECORDING:
		benchmark_active = false
		await get_tree().process_frame
		get_tree().quit()
		return

	await _reset_runtime_state()
	benchmark_active = false
	_suppress_game_save = false

# ================================================================
# REPRODUCCIÓN
# ================================================================

func _run_all_iterations() -> void:
	mode = Mode.REPLAYING

	if not _delete_file_if_exists(METRICS_PATH):
		_fail_benchmark("No se pudo eliminar el CSV anterior")
		return

	if not _ensure_metrics_file():
		_fail_benchmark("No se pudo crear el CSV")
		return

	for iteration in range(1, TOTAL_ITERATIONS + 1):
		_current_iteration = iteration
		_current_action_index = -1

		var reset_ok := await _reset_runtime_state()
		if not reset_ok:
			_fail_benchmark("No se pudo reiniciar la iteración %s" % iteration)
			return

		print("Calentamiento de iteración ", iteration)
		await get_tree().create_timer(WARMUP_SECONDS, true, false, true).timeout

		_start_metrics()
		iteration_started.emit(iteration)
		print("Ejecutando iteración ", iteration, " de ", TOTAL_ITERATIONS)

		var result := await _replay_scenario(_active_grid, _active_scenario)

		_stop_metrics()
		if not _append_metrics_to_csv():
			_fail_benchmark(
				"No se pudieron guardar las métricas de la iteración %s" % iteration
			)
			return

		var valid := bool(result.get("valid", false))
		iteration_finished.emit(iteration, valid)

		if not valid:
			_fail_benchmark(
				"Iteración %s inválida: %s"
				% [iteration, String(result.get("error", "sin detalle"))]
			)
			return

		print("Iteración ", iteration, " terminada correctamente")

		if iteration < TOTAL_ITERATIONS:
			await get_tree().create_timer(REST_SECONDS, true, false, true).timeout

	mode = Mode.OFF

	# Evita dejar o guardar el tablero de la última iteración.
	var final_reset_ok := await _reset_runtime_state()
	benchmark_active = false
	if final_reset_ok:
		_suppress_game_save = false

	print("Benchmark completado. Resultados: ", METRICS_PATH)
	benchmark_finished.emit(METRICS_PATH)

	if CLOSE_AFTER_BENCHMARK:
		_suppress_game_save = true
		await get_tree().process_frame
		get_tree().quit()

func _replay_scenario(grid: Grid, scenario: Dictionary) -> Dictionary:
	if grid == null:
		return {"valid": false, "error": "La Grid recibida es nula"}

	var actions = scenario.get("actions", [])
	if not actions is Array:
		return {"valid": false, "error": "El escenario no contiene un Array actions"}

	var scenario_duration_ms := int(
		scenario.get("duration_ms", RECORD_DURATION_MS)
	)

	_replay_start_ms = Time.get_ticks_msec()
	_current_action_index = -1
	print("Reproduciendo escenario con ", actions.size(), " acciones")

	for index in range(actions.size()):
		if not benchmark_active:
			return {"valid": false, "error": "El benchmark fue cancelado"}

		var action = actions[index]
		if not action is Dictionary:
			return {
				"valid": false,
				"error": "Acción inválida en índice %s" % index
			}

		_current_action_index = index
		await _wait_until_replay_time(int(action.get("start_time_ms", 0)))

		var validation := _validate_action_state(grid, action, index)
		if not bool(validation.get("valid", false)):
			return validation

		var execution := await _execute_action(grid, action, index)
		if not bool(execution.get("valid", false)):
			return execution

	await _wait_until_replay_time(scenario_duration_ms)
	return {"valid": true, "error": ""}

func _wait_until_replay_time(target_time_ms: int) -> void:
	while benchmark_active:
		var elapsed_ms := int(Time.get_ticks_msec() - _replay_start_ms)
		if elapsed_ms >= target_time_ms:
			return
		await get_tree().process_frame

func _validate_action_state(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	var kind := String(action.get("kind", ""))
	match kind:
		"drop":
			return _validate_drop_state(grid, action, action_index)
		"generate":
			return _validate_generate_state(grid, action, action_index)
		_:
			return {
				"valid": false,
				"error": "Tipo de acción desconocido en índice %s: %s"
				% [action_index, kind]
			}

func _validate_drop_state(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	var from_index := int(action.get("from_slot", -1))
	var to_index := int(action.get("to_slot", -1))

	if not _is_valid_slot_index(grid, from_index):
		return {"valid": false, "error": "from_slot fuera de rango en acción %s" % action_index}
	if not _is_valid_slot_index(grid, to_index):
		return {"valid": false, "error": "to_slot fuera de rango en acción %s" % action_index}

	var actual_from_id := _get_slot_item_id(grid.slots[from_index])
	var actual_to_id := _get_slot_item_id(grid.slots[to_index])
	var expected_from_id := String(action.get("from_item_id", ""))
	var expected_to_id := String(action.get("to_item_id", ""))

	if actual_from_id != expected_from_id:
		return {
			"valid": false,
			"error": (
				"Ítem diferente en slot %s, acción %s. Esperado: '%s'. Actual: '%s'"
				% [from_index, action_index, expected_from_id, actual_from_id]
			)
		}

	if actual_to_id != expected_to_id:
		return {
			"valid": false,
			"error": (
				"Ítem diferente en slot %s, acción %s. Esperado: '%s'. Actual: '%s'"
				% [to_index, action_index, expected_to_id, actual_to_id]
			)
		}

	return {"valid": true, "error": ""}

func _validate_generate_state(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	var generator_slot := int(action.get("generator_slot", -1))
	var target_slot := int(action.get("target_slot", -1))

	if not _is_valid_slot_index(grid, generator_slot):
		return {
			"valid": false,
			"error": "generator_slot fuera de rango en acción %s" % action_index
		}
	if not _is_valid_slot_index(grid, target_slot):
		return {
			"valid": false,
			"error": "target_slot fuera de rango en acción %s" % action_index
		}

	var expected_generator_id := String(action.get("generator_item_id", ""))
	var actual_generator_id := _get_slot_item_id(grid.slots[generator_slot])

	if actual_generator_id != expected_generator_id:
		return {
			"valid": false,
			"error": (
				"Generador diferente en slot %s, acción %s. Esperado: '%s'. Actual: '%s'"
				% [generator_slot, action_index, expected_generator_id, actual_generator_id]
			)
		}

	var replaces_generator := bool(action.get("replaced_generator", false))
	if replaces_generator:
		if target_slot != generator_slot:
			return {
				"valid": false,
				"error": "Una generación con reemplazo debe usar el mismo generator_slot y target_slot"
			}
	else:
		var target_id := _get_slot_item_id(grid.slots[target_slot])
		if not target_id.is_empty():
			return {
				"valid": false,
				"error": (
					"El slot de generación %s no está vacío en la acción %s. Contiene: '%s'"
					% [target_slot, action_index, target_id]
				)
			}

	return {"valid": true, "error": ""}

func _execute_action(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	var kind := String(action.get("kind", ""))
	match kind:
		"drop":
			return await _execute_drop_action(grid, action, action_index)
		"generate":
			return await _execute_generate_action(grid, action, action_index)
		_:
			return {"valid": false, "error": "Acción no soportada: %s" % kind}

func _execute_drop_action(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	if not grid.has_method("benchmark_replay_drag"):
		return {"valid": false, "error": "Grid no implementa benchmark_replay_drag()"}

	var result = await grid.call(
		"benchmark_replay_drag",
		int(action.get("from_slot", -1)),
		int(action.get("to_slot", -1)),
		int(action.get("duration_ms", 1))
	)

	if not result is Dictionary:
		return {
			"valid": false,
			"error": "benchmark_replay_drag() no devolvió un Dictionary en acción %s" % action_index
		}
	if not bool(result.get("ok", false)):
		return {
			"valid": false,
			"error": "Falló el drop %s: %s"
			% [action_index, String(result.get("error", "sin detalle"))]
		}

	var expected_result := String(action.get("expected_result", ""))
	var actual_result := String(result.get("result_type", ""))
	if actual_result != expected_result:
		return {
			"valid": false,
			"error": "Resultado diferente en acción %s. Esperado: %s. Actual: %s"
			% [action_index, expected_result, actual_result]
		}

	return {"valid": true, "error": ""}

func _execute_generate_action(
	grid: Grid,
	action: Dictionary,
	action_index: int
) -> Dictionary:
	if not grid.has_method("benchmark_replay_generate"):
		return {"valid": false, "error": "Grid no implementa benchmark_replay_generate()"}

	var result = await grid.call("benchmark_replay_generate", action)
	if not result is Dictionary:
		return {
			"valid": false,
			"error": "benchmark_replay_generate() no devolvió un Dictionary en acción %s" % action_index
		}
	if not bool(result.get("ok", false)):
		return {
			"valid": false,
			"error": "Falló la generación %s: %s"
			% [action_index, String(result.get("error", "sin detalle"))]
		}

	var expected_item_id := String(action.get("generated_item_id", ""))
	var actual_item_id := String(result.get("generated_item_id", ""))
	if actual_item_id != expected_item_id:
		return {
			"valid": false,
			"error": "Ítem generado diferente en acción %s. Esperado: '%s'. Actual: '%s'"
			% [action_index, expected_item_id, actual_item_id]
		}

	return {"valid": true, "error": ""}

func _is_valid_slot_index(grid: Grid, index: int) -> bool:
	return index >= 0 and index < grid.slots.size()

func _get_slot_item_id(slot: Slot) -> String:
	if slot == null or slot.is_slot_empty():
		return ""
	var item := slot.get_slot_item()
	if item == null:
		return ""
	return String(item.get_item_id())

# ================================================================
# VALIDACIÓN DEL JSON
# ================================================================

func _validate_scenario(scenario: Dictionary) -> Dictionary:
	if scenario.is_empty():
		return {"valid": false, "error": "El archivo está vacío"}
	if int(scenario.get("version", 0)) != SCENARIO_VERSION:
		return {
			"valid": false,
			"error": "Versión incompatible. Se esperaba %s" % SCENARIO_VERSION
		}
	if int(scenario.get("world_id", -1)) != TARGET_WORLD_ID:
		return {"valid": false, "error": "El escenario pertenece a otro mundo"}
	if int(scenario.get("duration_ms", 0)) <= 0:
		return {"valid": false, "error": "Duración inválida"}

	var actions = scenario.get("actions", null)
	if not actions is Array:
		return {"valid": false, "error": "actions no es un Array"}
	if actions.is_empty():
		return {"valid": false, "error": "El escenario no contiene acciones"}
	if int(scenario.get("action_count", -1)) != actions.size():
		return {
			"valid": false,
			"error": "action_count no coincide con actions.size()"
		}

	var previous_time := -1
	for index in range(actions.size()):
		var action = actions[index]
		if not action is Dictionary:
			return {"valid": false, "error": "Acción %s no es un Dictionary" % index}

		var kind := String(action.get("kind", ""))
		if kind not in ["drop", "generate"]:
			return {
				"valid": false,
				"error": "kind inválido en acción %s: %s" % [index, kind]
			}

		var action_time := int(action.get("start_time_ms", -1))
		if action_time < 0:
			return {
				"valid": false,
				"error": "start_time_ms inválido en acción %s" % index
			}
		if action_time < previous_time:
			return {"valid": false, "error": "Las acciones no están ordenadas por tiempo"}
		previous_time = action_time

		if kind == "drop":
			var expected_result := String(action.get("expected_result", ""))
			if expected_result not in ["move", "fusion", "swap"]:
				return {"valid": false, "error": "Drop inválido en acción %s" % index}

		if kind == "generate":
			if String(action.get("generator_item_id", "")).is_empty():
				return {
					"valid": false,
					"error": "generator_item_id vacío en acción %s" % index
				}
			if String(action.get("generated_item_id", "")).is_empty():
				return {
					"valid": false,
					"error": "generated_item_id vacío en acción %s" % index
				}

	return {"valid": true, "error": ""}

# ================================================================
# GUARDADO Y ARCHIVOS
# ================================================================

func should_skip_game_save() -> bool:
	return _suppress_game_save

func _cancel_pending_game_save() -> void:
	if ManagerGrids.has_method("cancel_pending_save"):
		ManagerGrids.cancel_pending_save()

func _create_directories() -> void:
	for path in [BENCHMARK_DIRECTORY, SCENARIO_DIRECTORY, RESULT_DIRECTORY]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error(
			"No se pudo abrir el JSON: %s. Error: %s"
			% [path, error_string(FileAccess.get_open_error())]
		)
		return {}

	var json_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_error := json.parse(json_text)
	if parse_error != OK:
		push_error(
			"JSON inválido en %s. Línea %s: %s"
			% [path, json.get_error_line(), json.get_error_message()]
		)
		return {}
	if not json.data is Dictionary:
		return {}
	return json.data

func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error(
			"No se pudo crear el JSON %s. Error: %s"
			% [path, error_string(FileAccess.get_open_error())]
		)
		return false
	file.store_string(JSON.stringify(data, "\t", false))
	file.close()
	return true

func _delete_file_if_exists(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if error != OK:
		push_error("No se pudo eliminar %s. Error: %s" % [path, error_string(error)])
		return false
	return true

# ================================================================
# MÉTRICAS
# ================================================================

func _ensure_metrics_file() -> bool:
	if FileAccess.file_exists(METRICS_PATH):
		return true

	var file := FileAccess.open(
		METRICS_PATH,
		FileAccess.WRITE
	)

	if file == null:
		push_error(
			"No se pudo crear el CSV %s. Error: %s"
			% [
				METRICS_PATH,
				error_string(
					FileAccess.get_open_error()
				)
			]
		)
		return false

	file.store_csv_line(
		PackedStringArray([
			"Tiempo_s",
			"FPS",
			"Memoria_RAM_MB",
			"CPU_ms",
			"Memoria_GPU_MB",
			"Iteracion",
			"Bateria_movil_porcentaje",
			"Bateria_mAh",
			"Corriente_mA",
			"Corriente_promedio_mA",
			"Energia_Wh",
			"Bateria_cargando"
		])
	)

	file.close()
	return true

func _start_metrics() -> void:
	_metric_rows.clear()
	_measurement_start_ms = Time.get_ticks_msec()
	_sample_elapsed_seconds = 0.0
	_sample_frame_count = 0
	_sample_cpu_ms_sum = 0.0
	_measuring = true

func _collect_metric_frame(delta: float) -> void:
	_sample_elapsed_seconds += delta
	_sample_frame_count += 1
	var process_seconds := Performance.get_monitor(Performance.TIME_PROCESS)
	_sample_cpu_ms_sum += float(process_seconds) * 1000.0
	if _sample_elapsed_seconds >= SAMPLE_INTERVAL_SECONDS:
		_flush_metric_sample()

func _flush_metric_sample() -> void:
	if _sample_frame_count <= 0:
		return

	if _sample_elapsed_seconds <= 0.0:
		return

	var elapsed_seconds := float(
		Time.get_ticks_msec()
		- _measurement_start_ms
	) / 1000.0

	var fps := (
		float(_sample_frame_count)
		/ _sample_elapsed_seconds
	)

	var average_cpu_ms := (
		_sample_cpu_ms_sum
		/ float(_sample_frame_count)
	)

	var ram_mb := _get_ram_memory_mb()
	var gpu_mb := _get_gpu_memory_mb()

	# Métricas Android.
	var battery_percent := _get_battery_percent()
	var battery_mah := _get_battery_charge_counter()
	var current_now_ma := _get_battery_current_now()
	var current_average_ma := _get_battery_current_average()
	var energy_wh := _get_battery_energy_counter()
	var battery_charging := _get_battery_is_charging()

	_metric_rows.append(
		PackedFloat64Array([
			elapsed_seconds,
			fps,
			ram_mb,
			average_cpu_ms,
			gpu_mb,
			float(_current_iteration),
			battery_percent,
			battery_mah,
			current_now_ma,
			current_average_ma,
			energy_wh,
			battery_charging
		])
	)

	_sample_elapsed_seconds = 0.0
	_sample_frame_count = 0
	_sample_cpu_ms_sum = 0.0

func _stop_metrics() -> void:
	if not _measuring:
		return
	if _sample_frame_count > 0:
		_flush_metric_sample()
	_measuring = false

func _append_metrics_to_csv() -> bool:
	if _metric_rows.is_empty():
		return true
	if not _ensure_metrics_file():
		return false

	var file := FileAccess.open(METRICS_PATH, FileAccess.READ_WRITE)
	if file == null:
		return false
	file.seek_end()

	for row in _metric_rows:
		var csv_row := PackedStringArray()
		for value in row:
			csv_row.append(str(value))
		file.store_csv_line(csv_row)

	file.close()
	_metric_rows.clear()
	return true

func _get_ram_memory_mb() -> float:
	if OS.get_name() == "Android" and _android_debug_class != null:
		var pss_kb = _android_debug_class.getPss()
		if not _consume_java_exception():
			var pss_value := float(pss_kb)
			if pss_value > 0.0:
				return pss_value / 1024.0

	var memory_bytes := float(OS.get_static_memory_usage())
	if memory_bytes <= 0.0:
		return UNAVAILABLE_VALUE
	return memory_bytes * BYTES_TO_MB

func _get_gpu_memory_mb() -> float:
	var memory_bytes := float(
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	)
	if memory_bytes <= 0.0:
		return UNAVAILABLE_VALUE
	return memory_bytes * BYTES_TO_MB

# ================================================================
# MÉTRICAS DE BATERÍA ANDROID
# ================================================================

# Android devuelve Integer.MIN_VALUE cuando una propiedad int
# no está disponible (para targetSdk >= Android 9 / API 28).
const ANDROID_INT_MIN: int = -2147483648

# getLongProperty() devuelve Long.MIN_VALUE si la propiedad
# no está soportada.
const ANDROID_LONG_MIN: int = -9223372036854775807 - 1


func _android_battery_available() -> bool:
	return (
		OS.get_name() == "Android"
		and _android_battery_manager != null
		and _android_battery_class != null
	)


# ------------------------------------------------
# PORCENTAJE DE BATERÍA
# ------------------------------------------------
# Devuelve:
#   0–100 = porcentaje restante
#   NAN   = no disponible
#
# BATTERY_PROPERTY_CAPACITY ya viene expresado
# como porcentaje entero.
func _get_battery_percent() -> float:
	if not _android_battery_available():
		return NAN

	var property_id = (
		_android_battery_class
		.BATTERY_PROPERTY_CAPACITY
	)

	var raw_value: int = int(
		_android_battery_manager.getIntProperty(
			property_id
		)
	)

	if _consume_java_exception():
		return NAN

	if raw_value == ANDROID_INT_MIN:
		return NAN

	if raw_value < 0 or raw_value > 100:
		return NAN

	return float(raw_value)


# ------------------------------------------------
# CARGA RESTANTE DE LA BATERÍA
# ------------------------------------------------
# Android entrega µAh.
# Se transforma aquí a mAh para que el CSV quede:
#
# Bateria_mAh
#
# IMPORTANTE:
# esto NO es "consumo".
# Es la carga restante en ese instante.
func _get_battery_charge_counter() -> float:
	if not _android_battery_available():
		return NAN

	var property_id = (
		_android_battery_class
		.BATTERY_PROPERTY_CHARGE_COUNTER
	)

	var charge_uah: int = int(
		_android_battery_manager.getIntProperty(
			property_id
		)
	)

	if _consume_java_exception():
		return NAN

	if charge_uah == ANDROID_INT_MIN:
		return NAN

	# Una carga restante negativa no tiene sentido.
	if charge_uah < 0:
		return NAN

	# µAh -> mAh
	return float(charge_uah) / 1000.0


# ------------------------------------------------
# CORRIENTE INSTANTÁNEA
# ------------------------------------------------
# Android entrega µA.
#
# Valores negativos:
#   batería descargándose
#
# Valores positivos:
#   batería cargándose
#
# NO se debe rechazar un valor por ser negativo.
func _get_battery_current_now() -> float:
	if not _android_battery_available():
		return NAN

	var property_id = (
		_android_battery_class
		.BATTERY_PROPERTY_CURRENT_NOW
	)

	var current_ua: int = int(
		_android_battery_manager.getIntProperty(
			property_id
		)
	)

	if _consume_java_exception():
		return NAN

	if current_ua == ANDROID_INT_MIN:
		return NAN

	# µA -> mA
	return float(current_ua) / 1000.0


# ------------------------------------------------
# CORRIENTE PROMEDIO CALCULADA POR EL DISPOSITIVO
# ------------------------------------------------
# Útil como métrica secundaria de validación.
#
# Android NO garantiza cuál es la ventana temporal
# utilizada para calcular este promedio.
func _get_battery_current_average() -> float:
	if not _android_battery_available():
		return NAN

	var property_id = (
		_android_battery_class
		.BATTERY_PROPERTY_CURRENT_AVERAGE
	)

	var current_ua: int = int(
		_android_battery_manager.getIntProperty(
			property_id
		)
	)

	if _consume_java_exception():
		return NAN

	if current_ua == ANDROID_INT_MIN:
		return NAN

	# µA -> mA
	return float(current_ua) / 1000.0


# ------------------------------------------------
# ENERGÍA RESTANTE
# ------------------------------------------------
# Android entrega BATTERY_PROPERTY_ENERGY_COUNTER
# como LONG en nWh.
#
# Por eso debe utilizarse getLongProperty(),
# NO getIntProperty().
func _get_battery_energy_counter() -> float:
	if not _android_battery_available():
		return NAN

	var property_id = (
		_android_battery_class
		.BATTERY_PROPERTY_ENERGY_COUNTER
	)

	var energy_nwh: int = int(
		_android_battery_manager.getLongProperty(
			property_id
		)
	)

	if _consume_java_exception():
		return NAN

	if energy_nwh == ANDROID_LONG_MIN:
		return NAN

	if energy_nwh < 0:
		return NAN

	# nWh -> Wh
	return float(energy_nwh) / 1_000_000_000.0


# ------------------------------------------------
# COMPROBACIÓN DE CARGA
# ------------------------------------------------
# 0 = no cargando
# 1 = cargando
# NAN = no disponible
#
# Para una prueba válida de batería debería ser
# 0 durante toda la ejecución.
func _get_battery_is_charging() -> float:
	if not _android_battery_available():
		return NAN

	var charging = (
		_android_battery_manager.isCharging()
	)

	if _consume_java_exception():
		return NAN

	return 1.0 if bool(charging) else 0.0


# ================================================================
# ANDROID
# ================================================================

func _initialize_android_metrics() -> void:
	if OS.get_name() != "Android":
		return

	_android_debug_class = JavaClassWrapper.wrap("android.os.Debug")
	_android_battery_class = JavaClassWrapper.wrap("android.os.BatteryManager")

	if _consume_java_exception():
		_android_debug_class = null
		_android_battery_class = null
		return

	if not Engine.has_singleton("AndroidRuntime"):
		return

	_android_runtime = Engine.get_singleton("AndroidRuntime")
	if _android_runtime == null:
		return

	var context = _android_runtime.getApplicationContext()
	if _consume_java_exception() or context == null:
		return

	var context_class = JavaClassWrapper.wrap("android.content.Context")
	if context_class == null:
		return

	_android_battery_manager = context.getSystemService(context_class.BATTERY_SERVICE)
	if _consume_java_exception():
		_android_battery_manager = null

func _consume_java_exception() -> bool:
	if not JavaClassWrapper.has_method("get_exception"):
		return false
	var exception = JavaClassWrapper.get_exception()
	if exception == null:
		return false
	push_warning("Excepción Java durante benchmark: %s" % str(exception))
	return true

# ================================================================
# ERROR
# ================================================================

func _fail_benchmark(message: String) -> void:
	if _measuring:
		_stop_metrics()
		_append_metrics_to_csv()

	_cancel_pending_game_save()
	benchmark_active = false
	mode = Mode.OFF
	_recording_timer = null

	# Se mantiene true para no guardar un estado incompleto.
	_suppress_game_save = true

	push_error("ManagerBenchmark: %s" % message)
	benchmark_failed.emit(message)
