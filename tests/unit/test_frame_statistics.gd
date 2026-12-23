extends "res://tests/test_case.gd"


func test_empty() -> void:
	var statistics: FrameStatistics = FrameStatistics.new()
	check_equal(statistics.get_average_fps(), 0.0, "gemiddelde")
	check_equal(statistics.get_low_fps(), 0.0, "traagste")


func test_average_and_slowest_frames() -> void:
	var statistics: FrameStatistics = FrameStatistics.new()
	for i: int in range(98):
		statistics.add(0.01)
	statistics.add(0.05)
	statistics.add(0.05)
	check(absf(statistics.get_average_fps() - 92.6) < 0.1, "gemiddelde weegt trage frames mee")
	check(absf(statistics.get_low_fps() - 20.0) < 0.1, "traagste 1%")


func test_one_hiccup_counts_in_a_long_measurement() -> void:
	var statistics: FrameStatistics = FrameStatistics.new()
	for i: int in range(199):
		statistics.add(0.01)
	statistics.add(0.5)
	check(statistics.get_low_fps() < statistics.get_average_fps(), "traagste onder gemiddelde")
