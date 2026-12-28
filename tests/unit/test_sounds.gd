extends "res://tests/test_case.gd"

const FOLDER: String = "user://test_sounds/"


func test_sound_names_without_number() -> void:
	check_equal(LocalSounds.get_sound_name("res://assets/audio/explosion_large_2.wav"), "explosion_large", "nummer valt weg")
	check_equal(LocalSounds.get_sound_name("res://assets/audio/cannon_heavy.wav"), "cannon_heavy", "zonder nummer")


func test_local_sounds_are_found_in_order() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for index: int in [1, 2, 4]:
		var stream: AudioStreamWAV = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 32000
		stream.data = PackedByteArray([0, 0, 1, 0, 2, 0, 3, 0])
		stream.save_to_wav("%sboom_%d.wav" % [FOLDER, index])
	check_equal(LocalSounds.load_variants(FOLDER, "boom").size(), 2, "na een gat in de nummers stopt het")
	check_equal(LocalSounds.load_variants(FOLDER, "stil").size(), 0, "geen bestand")
	for index: int in [1, 2, 4]:
		DirAccess.remove_absolute("%sboom_%d.wav" % [FOLDER, index])
	DirAccess.remove_absolute(FOLDER)


func test_without_local_files_the_normal_sound_stays() -> void:
	var choices: Array[AudioStream] = [UiSound.CLICK]
	check(LocalSounds.replace(choices)[0] == UiSound.CLICK, "gewone geluid blijft")


func test_soldiers_and_vehicles_sound_different() -> void:
	check(UiSound.UNIT_READY != UiSound.VEHICLE_READY, "eigen signaal")


func test_a_local_loop_repeats_until_its_end() -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 32000
	var data: PackedByteArray = PackedByteArray()
	data.resize(3200)
	stream.data = data
	LocalSounds.make_loop(stream)
	check_equal(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "herhaalt")
	check_equal(stream.loop_end, 1600, "tot het laatste monster")


func test_without_a_local_loop_the_normal_one_stays() -> void:
	check(LocalSounds.replace_loop(UiSound.AMBIENCE) == UiSound.AMBIENCE, "gewone lus blijft")


func test_a_whistle_ends_at_the_impact() -> void:
	check_equal(BattleSound.get_whistle_start(2.0, 0.5), 1.5, "korte vlucht: alleen het laatste stuk")
	check_equal(BattleSound.get_whistle_start(2.0, 3.0), 0.0, "lange vlucht: de hele fluit")


func test_the_menu_has_its_own_click() -> void:
	UiSound.play_loop(UiSound.MENU_MUSIC, GameSettings.MUSIC_BUS)
	check(UiSound.is_in_menu(), "hoofdmenu: roffel")
	UiSound.play_loop(UiSound.AMBIENCE, GameSettings.MUSIC_BUS)
	check(not UiSound.is_in_menu(), "gevecht: gewone klik")


func test_the_menu_music_repeats() -> void:
	check((UiSound.MENU_MUSIC as AudioStreamOggVorbis).loop, "herhaalt")
