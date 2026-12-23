extends SceneTree
## Testrunner. Gebruik tools/run_tests.sh; dat script controleert ook het log,
## omdat Godot bij scriptfouten toch exitcode 0 kan geven.

const TestCase := preload("res://tests/test_case.gd")
const UNIT_DIR: String = "res://tests/unit"
const SCRIPT_DIRS: Array[String] = ["res://src", "res://tests"]

var _failed: int = 0
var _passed: int = 0


func _initialize() -> void:
	for dir: String in SCRIPT_DIRS:
		_check_scripts_compile(dir)
	for path: String in _find_scripts(UNIT_DIR):
		if path.get_file().begins_with("test_"):
			_run_file(path)

	if _failed > 0 or _passed == 0:
		print("TESTS GEFAALD: %d gefaald, %d geslaagd" % [_failed, _passed])
		quit(1)
		return
	print("TESTS GESLAAGD: %d" % _passed)
	quit(0)


func _check_scripts_compile(dir: String) -> void:
	for path: String in _find_scripts(dir):
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			_report(path, PackedStringArray(["script compileert niet"]))


func _run_file(path: String) -> void:
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		return # Al gemeld door _check_scripts_compile.

	var ran: int = 0
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		ran += 1
		# Elke test krijgt een eigen instantie, zodat tests elkaar niet beïnvloeden.
		var test: TestCase = script.new()
		test.call(method_name)
		if test.check_count == 0:
			test.failures.append("test voerde geen enkele controle uit")
		_report("%s::%s" % [path.get_file(), method_name], test.failures)
	if ran == 0:
		_report(path, PackedStringArray(["bestand bevat geen tests"]))


func _report(label: String, failures: PackedStringArray) -> void:
	if failures.is_empty():
		_passed += 1
		print("  ok      %s" % label)
		return
	_failed += 1
	for failure: String in failures:
		print("  GEFAALD %s: %s" % [label, failure])


func _find_scripts(dir: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "gd":
			result.append(dir.path_join(file))
	for sub_dir: String in DirAccess.get_directories_at(dir):
		result.append_array(_find_scripts(dir.path_join(sub_dir)))
	return result
