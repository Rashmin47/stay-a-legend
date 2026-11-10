extends SceneTree
## Headless test runner, called by tools/check.sh:
##   Godot --headless --path . -s res://tests/run_tests.gd
## 1. Loads every .gd, .tscn and .tres under res:// to catch parse errors and broken references.
## 2. Runs every test_*() method in res://tests/test_*.gd (scripts extend TestCase).

const SKIP_DIRS: PackedStringArray = ["res://addons", "res://build", "res://android"]
const LOAD_EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres"]
const TEST_DIR: String = "res://tests"

var _loaded: int = 0
var _load_failures: int = 0
var _tests_run: int = 0
var _tests_failed: int = 0


func _initialize() -> void:
	var files: PackedStringArray = []
	_collect_files("res://", files)
	for path: String in files:
		_check_load(path)
	_run_tests()
	print("TESTS: %d files loaded, %d load failures, %d tests run, %d failed" % [
		_loaded, _load_failures, _tests_run, _tests_failed])
	quit(1 if _load_failures + _tests_failed > 0 else 0)


func _collect_files(dir_path: String, out: PackedStringArray) -> void:
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() in LOAD_EXTENSIONS:
			out.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		var sub_path: String = dir_path.path_join(sub_dir)
		if sub_dir.begins_with(".") or sub_path in SKIP_DIRS:
			continue
		_collect_files(sub_path, out)


func _check_load(path: String) -> void:
	var resource: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
	var script: GDScript = resource as GDScript
	var broken_script: bool = script != null and not script.can_instantiate() and not script.is_abstract()
	if resource == null or broken_script:
		_load_failures += 1
		printerr("FAIL load: %s" % path)
	else:
		_loaded += 1


func _run_tests() -> void:
	for file_name: String in DirAccess.get_files_at(TEST_DIR):
		if file_name.begins_with("test_") and file_name.get_extension() == "gd" and file_name != "test_case.gd":
			_run_test_file(TEST_DIR.path_join(file_name))


func _run_test_file(path: String) -> void:
	var script: GDScript = load(path) as GDScript
	if script == null:
		return  # Already counted as a load failure.
	var instance: Object = script.new()
	if not instance is TestCase:
		_tests_failed += 1
		printerr("FAIL %s: test scripts must extend TestCase" % path)
		return
	var test_case: TestCase = instance as TestCase
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		_tests_run += 1
		var before: int = test_case.failures.size()
		test_case.call(method_name)
		var new_failures: PackedStringArray = test_case.failures.slice(before)
		if new_failures.is_empty():
			print("  pass %s::%s" % [path.get_file(), method_name])
		else:
			_tests_failed += 1
			for failure: String in new_failures:
				printerr("FAIL %s::%s: %s" % [path.get_file(), method_name, failure])
