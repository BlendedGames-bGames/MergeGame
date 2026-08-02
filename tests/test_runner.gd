extends Node
class_name TestRunner

# --- Parámetros configurables ---
@export var repetitions : int = 10
@export var items_count : int = 300
@export var merges_count : int = 150
@export var generators_count : int = 50
@export var moves_count : int = 100

var current_iteration : int = 0
var perf_test : PerformanceTest
var stress_test : StressTest

# Almacén de métricas para cálculos estadísticos
var fps_samples : Array = []
var ram_samples : Array = []
var cpu_samples : Array = []
var gpu_samples : Array = []

func _ready():
	perf_test = PerformanceTest.new()
	add_child(perf_test)
	# Cargar la escena Test.tscn que contiene StressTest
	var stress_scene = load("res://tests/Test.tscn")
	stress_test = stress_scene.instantiate() as StressTest
	add_child(stress_test)
	run_next_iteration()

func run_next_iteration():
	if current_iteration >= repetitions:
		print("✅ Todas las pruebas completadas.")
		_append_statistics()
		perf_test._save_csv()
		return
	
	print("▶ Iteración %s iniciada..." % current_iteration)

	# Ejecutar pruebas de estrés con parámetros configurables
	stress_test.run_mass_addition(items_count)
	stress_test.run_mass_merges(merges_count)
	stress_test.run_generators(generators_count)
	stress_test.run_inventory_moves(moves_count)

	# Capturar métricas de esta iteración usando PerformanceTest
	perf_test.capture_metrics(current_iteration)

	# Guardar muestras para estadística
	var last_line = perf_test.log_data.back().split(",")
	fps_samples.append(float(last_line[1]))
	ram_samples.append(float(last_line[2]))
	cpu_samples.append(float(last_line[3]))
	gpu_samples.append(float(last_line[4]))

	current_iteration += 1

	# Esperar un poco antes de la siguiente iteración
	await get_tree().create_timer(1.0).timeout
	run_next_iteration()

# --- Cálculo de estadísticas ---
func _append_statistics():
	perf_test.log_data.append("Resumen Estadístico")
	perf_test.log_data.append("Métrica,Promedio,Desviación_Estándar")

	_append_stat_line("FPS", fps_samples)
	_append_stat_line("RAM", ram_samples)
	_append_stat_line("CPU", cpu_samples)
	_append_stat_line("GPU", gpu_samples)

func _append_stat_line(name: String, samples: Array):
	var mean = _mean(samples)
	var stddev = _stddev(samples, mean)
	perf_test.log_data.append("%s,%s,%s" % [name, mean, stddev])

func _mean(samples: Array) -> float:
	var total = 0.0
	for s in samples:
		total += s
	return total / samples.size()

func _stddev(samples: Array, mean: float) -> float:
	var variance = 0.0
	for s in samples:
		variance += pow(s - mean, 2)
	variance /= samples.size()
	return sqrt(variance)
