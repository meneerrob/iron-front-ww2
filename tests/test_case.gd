extends RefCounted
## Basis voor alle tests. Elke methode die met "test_" begint is een test.
## Tests zijn synchroon: "await" wordt niet ondersteund.

var failures: PackedStringArray = PackedStringArray()
var check_count: int = 0


func check(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(
		typeof(actual) == typeof(expected) and actual == expected,
		"%s (verwacht: %s, gekregen: %s)" % [message, expected, actual]
	)
