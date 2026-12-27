class_name BattleSound
extends Node2D
## Geluiden van het gevecht, op de plek waar ze klinken.

const SMALL: Array[AudioStream] = [
	preload("res://assets/audio/explosion_small_1.wav"),
	preload("res://assets/audio/explosion_small_2.wav"),
]
const LARGE: Array[AudioStream] = [
	preload("res://assets/audio/explosion_large_1.wav"),
	preload("res://assets/audio/explosion_large_2.wav"),
]
const COLLAPSE: Array[AudioStream] = [preload("res://assets/audio/collapse.wav")]
const WHISTLE: Array[AudioStream] = [preload("res://assets/audio/shell_whistle.wav")]
const PLANE: Array[AudioStream] = [preload("res://assets/audio/plane.wav")]
const TREE_FALL: Array[AudioStream] = [preload("res://assets/audio/tree_fall.wav")]
const TRAIN_WHISTLE: Array[AudioStream] = [preload("res://assets/audio/train_whistle.wav")]
const TRAIN_ARRIVAL: Array[AudioStream] = [preload("res://assets/audio/train_arrival.wav")]
const TRAIN_STEAM: Array[AudioStream] = [preload("res://assets/audio/train_steam.wav")]
const FLAK: Array[AudioStream] = [
	preload("res://assets/audio/machine_gun_1.wav"),
	preload("res://assets/audio/machine_gun_2.wav"),
]
const ENGINE: AudioStream = preload("res://assets/audio/engine_loop.wav")

## Echte opnames klinken langer na dan de oude geluiden.
const VOICES: int = 40
const MAX_DISTANCE: float = 2600.0
## Dezelfde soort klinkt niet vaker dan dit, anders wordt het een brij.
const MIN_INTERVAL: float = 0.05
## Het geluid van een vliegtuig is na zoveel seconden op zijn hardst.
const PLANE_LEAD: float = 3.2
const ENGINE_SILENT_DB: float = -60.0

var _simulation: Simulation
var _players: Array[AudioStreamPlayer2D] = []
var _engine: AudioStreamPlayer
var _last_played: Dictionary[AudioStream, float] = {}
var _time: float = 0.0


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	for i: int in range(VOICES):
		var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player.bus = GameSettings.EFFECTS_BUS
		player.max_distance = MAX_DISTANCE
		player.attenuation = 1.6
		add_child(player)
		_players.append(player)
	_engine = AudioStreamPlayer.new()
	_engine.stream = LocalSounds.replace_loop(ENGINE)
	_engine.bus = GameSettings.EFFECTS_BUS
	_engine.volume_db = ENGINE_SILENT_DB
	add_child(_engine)
	_engine.play()
	simulation.combat.shot_fired.connect(_on_shot_fired)
	simulation.combat.projectile_launched.connect(_on_projectile_launched)
	simulation.combat.projectile_hit.connect(
		func(projectile: Projectile) -> void: _play_impact(projectile)
	)
	simulation.unit_died.connect(_on_unit_died)
	simulation.building_destroyed.connect(_on_building_destroyed)
	simulation.obstacle_destroyed.connect(_on_obstacle_destroyed)
	simulation.barrage_added.connect(_on_barrage_added)
	simulation.bridge_blown.connect(_on_bridge_blown)
	simulation.gun_fired.connect(
		func(gun: Building) -> void: _play(Simulation.ARTILLERY.sounds, gun.position, 5.0)
	)
	simulation.air.strike_added.connect(
		func(strike: AirStrike) -> void: _play_plane(strike)
	)
	simulation.air.landing_added.connect(
		func(landing: PlaneLanding) -> void:
			await get_tree().create_timer(-landing.elapsed - PLANE_LEAD, false).timeout
			_play(PLANE, landing.touchdown, 4.0)
	)
	simulation.air.flak_fired.connect(
		func(gun: Building, _strike: AirStrike) -> void: _play(FLAK, gun.position, 0.0)
	)
	simulation.air.strike_crashed.connect(
		func(strike: AirStrike) -> void: _play(LARGE, strike.get_position(), 2.0)
	)
	simulation.trains.train_departing.connect(
		func(train: Train) -> void: _play(TRAIN_WHISTLE, _get_middle(train), 4.0)
	)
	simulation.trains.train_added.connect(_on_train_added)
	simulation.trains.train_halted.connect(
		func(train: Train) -> void: _play(TRAIN_STEAM, _get_middle(train), 0.0)
	)
	simulation.combat.shell_landed.connect(
		func(at: Vector2, weapon: WeaponType) -> void:
			if weapon == AirSupport.STRAFE:
				_play(weapon.sounds, at, 2.0)
			else:
				_play(LARGE, at, -2.0)
	)


func _process(delta: float) -> void:
	_time += delta
	var target: float = get_engine_volume(_count_moving_vehicles())
	_engine.volume_db = lerpf(_engine.volume_db, target, minf(1.0, delta * 4.0))


## Meer voertuigen in beeld klinken iets harder, maar niet eindeloos.
static func get_engine_volume(vehicles: int) -> float:
	return ENGINE_SILENT_DB if vehicles == 0 else minf(-6.0, -20.0 + 4.0 * log(vehicles) / log(2.0))


func _count_moving_vehicles() -> int:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var count: int = 0
	for unit: Unit in _simulation.units:
		if unit.type.is_vehicle() and unit.movement.is_stepping:
			count += 1 if view.has_point(IsoMath.ground_to_screen(unit.position)) else 0
	return count


func _on_shot_fired(shooter: Entity, _target: Entity) -> void:
	_play(shooter.get_weapon().sounds, shooter.position, 0.0)


## Wat met een boog valt, fluit bij het doel. De fluit eindigt bij de inslag, dus
## bij een korte vlucht klinkt alleen het laatste stuk.
func _on_projectile_launched(projectile: Projectile) -> void:
	if not projectile.weapon.is_indirect:
		return
	var flight: float = projectile.position.distance_to(projectile.goal) / projectile.weapon.projectile_speed
	var length: float = LocalSounds.replace(WHISTLE)[0].get_length()
	_play(WHISTLE, projectile.goal, -4.0, get_whistle_start(length, flight))


static func get_whistle_start(length: float, flight: float) -> float:
	return maxf(0.0, length - flight)


func _play_impact(projectile: Projectile) -> void:
	if projectile.weapon.is_heavy_shell():
		_play(LARGE, projectile.position, -1.0)
	else:
		_play(SMALL, projectile.position, -4.0)


func _on_unit_died(unit: Unit) -> void:
	if unit.type.is_vehicle():
		_play(LARGE, unit.position, 0.0)


func _on_building_destroyed(building: Building) -> void:
	_play(LARGE, building.position, 2.0)
	_play(COLLAPSE, building.position, 0.0)


func _on_bridge_blown(area: Rect2i) -> void:
	_play(LARGE, area.get_center(), 5.0)
	_play(COLLAPSE, area.get_center(), 3.0)


func _on_obstacle_destroyed(obstacle: Obstacle) -> void:
	if obstacle.type.is_forest:
		_play(TREE_FALL, obstacle.position, -2.0)
	elif obstacle.type.is_explosive:
		_play(LARGE, obstacle.position, 5.0)
	elif obstacle.type.rubble_texture != null:
		_play(LARGE, obstacle.position, -3.0)
		_play(COLLAPSE, obstacle.position, 0.0)


## Vlak na de fluit rijdt de trein hoorbaar binnen.
func _on_train_added(train: Train) -> void:
	_play(TRAIN_WHISTLE, _get_middle(train), 6.0)
	await get_tree().create_timer(TrainSystem.WARNING_SECONDS + 1.0, false).timeout
	_play(TRAIN_ARRIVAL, _get_middle(train), 3.0)


func _get_middle(train: Train) -> Vector2:
	return Vector2(train.goal + train.get_length() * 0.5, train.row)


## Een aangekondigde aanval is pas te horen als de vliegtuigen er bijna zijn.
func _play_plane(strike: AirStrike) -> void:
	if strike.elapsed < 0.0:
		await get_tree().create_timer(-strike.elapsed, false).timeout
	_play(PLANE, strike.target, 4.0)


func _on_barrage_added(barrage: Barrage) -> void:
	barrage.shell_announced.connect(
		func(at: Vector2, _seconds: float) -> void: _play(WHISTLE, at, 0.0)
	)


func _play(sounds: Array[AudioStream], cell: Vector2, volume_db: float, start: float = 0.0) -> void:
	if sounds.is_empty():
		return
	var choices: Array[AudioStream] = LocalSounds.replace(sounds)
	# De eerste variant staat voor de hele soort.
	if _time - _last_played.get(choices[0], -1.0) < MIN_INTERVAL:
		return
	for player: AudioStreamPlayer2D in _players:
		if player.playing:
			continue
		_last_played[choices[0]] = _time
		player.stream = choices.pick_random()
		player.position = IsoMath.ground_to_screen(cell)
		player.volume_db = volume_db + randf_range(-2.0, 1.0)
		player.pitch_scale = randf_range(0.93, 1.07)
		player.play(start)
		return
