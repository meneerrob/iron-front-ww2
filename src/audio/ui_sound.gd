class_name UiSound
extends RefCounted
## Geluiden zonder plek op de kaart: knoppen, meldingen en de lus op de
## achtergrond. Werkt in elke scene en ook tijdens een pauze.

const CLICK: AudioStream = preload("res://assets/audio/ui_click.wav")
const MENU_CLICK: AudioStream = preload("res://assets/audio/ui_menu_click.wav")
const SELECT: AudioStream = preload("res://assets/audio/ui_select.wav")
const ORDER: AudioStream = preload("res://assets/audio/ui_order.wav")
const DENIED: AudioStream = preload("res://assets/audio/ui_denied.wav")
const PLACE: AudioStream = preload("res://assets/audio/ui_place.wav")
const BUILDING_READY: AudioStream = preload("res://assets/audio/ui_building_ready.wav")
const UNIT_READY: AudioStream = preload("res://assets/audio/ui_unit_ready.wav")
const VEHICLE_READY: AudioStream = preload("res://assets/audio/ui_vehicle_ready.wav")
const SELL: AudioStream = preload("res://assets/audio/ui_sell.wav")
const ALERT: AudioStream = preload("res://assets/audio/ui_alert.wav")
const SIREN: AudioStream = preload("res://assets/audio/air_raid_siren.wav")
const RADIO: AudioStream = preload("res://assets/audio/ui_radio.wav")
const OBJECTIVE: AudioStream = preload("res://assets/audio/ui_objective.wav")
const VICTORY: AudioStream = preload("res://assets/audio/victory.wav")
const DEFEAT: AudioStream = preload("res://assets/audio/defeat.wav")
const MENU_MUSIC: AudioStream = preload("res://assets/audio/menu_music.ogg")
const AMBIENCE: AudioStream = preload("res://assets/audio/ambience_loop.wav")

const VOICES: int = 6
## Komen er veel soldaten tegelijk aan, dan klinkt hun signaal één keer.
const MIN_INTERVAL_MSEC: int = 80

static var _players: Array[AudioStreamPlayer] = []
static var _loop: AudioStreamPlayer
static var _next: int = 0
static var _last_played: Dictionary[AudioStream, int] = {}


static func play(stream: AudioStream) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_played.get(stream, -MIN_INTERVAL_MSEC) < MIN_INTERVAL_MSEC:
		return
	_last_played[stream] = now
	if _players.is_empty():
		for i: int in range(VOICES):
			_players.append(_create_player(GameSettings.INTERFACE_BUS))
	_play_on(_players[_next], LocalSounds.replace([stream]).pick_random())
	_next = (_next + 1) % VOICES


## In het hoofdmenu klinkt een klik als een korte roffel; in het gevecht zou dat afleiden.
static func play_click() -> void:
	play(MENU_CLICK if is_in_menu() else CLICK)


static func is_in_menu() -> bool:
	return _loop != null and _loop.stream == MENU_MUSIC


static func play_loop(stream: AudioStream, bus: StringName) -> void:
	if _loop == null:
		_loop = _create_player(bus)
	if _loop.stream != stream:
		_loop.bus = bus
		_play_on(_loop, stream)


static func _create_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(player)
	return player


## Bij het eerste geluid staat de speler nog niet in de boom.
static func _play_on(player: AudioStreamPlayer, stream: AudioStream) -> void:
	player.stream = stream
	if player.is_inside_tree():
		player.play()
	else:
		player.play.call_deferred()
