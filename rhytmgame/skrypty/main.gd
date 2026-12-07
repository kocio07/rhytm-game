extends Node2D

@export var tile_scene: PackedScene
@export var bpm: float = 120.0
@export var approach_time: float = 2.0
@export var hit_window: float = 0.16
@export var miss_window: float = 0.22

@export_group("Tory")
## szerokosc torów
@export var lane_spacing: float = 130.0
## szerokość kafelka
@export var tile_width: float = 125.0
## automatyczne zmniejszanie w razie potrzeby
@export var auto_fit_to_screen: bool = true
@export var lane_color: Color = Color(0.0, 0.0, 0.0, 1.0)
@export var separator_color: Color = Color("#FF2BD6")
@export var separator_width: float = 4.0

@export_group("Punkty")
## ile punktów za każde trafienie (przed mnożnikiem)
@export var points_per_hit: int = 100
## co ile combo mnożnik rośnie o 1 (10 = x2 przy 10 combo, x3 przy 20 itd.)
@export var combo_step: int = 10
## maksymalny mnożnik (0 = bez limitu)
@export var max_multiplier: int = 5
@export var score_color: Color = Color("#00F0FF")
## o ile napis z punktami powiększa się przy trafieniu
@export var score_pop_strength: float = 0.25

@export_group("Hit line")
## kolor linii trafienia w spoczynku
@export var hit_line_color: Color = Color.WHITE
## grubość linii w pikselach
@export var hit_line_height: float = 10.0
## wysokość poświaty nad linią po trafieniu
@export var hit_glow_height: float = 140.0
## im większa liczba tym krótszy błysk linii
@export var hit_flash_speed: float = 4.0

@export_group("Effects")
## im większa liczba tym mniejszy błysk
@export var flash_speed: float = 5.0
## siła błysku 0 albo 1
@export_range(0.0, 1.0) var flash_alpha: float = 0.25
@export var flash_color: Color = Color.WHITE

@export_group("Nagrywanie chartu")
@export var record_mode: bool = false
@export var record_pitch_scale: float = 0.75
@export var snap_step: float = 0.25 # 0.25 = szesnastka 0.5 = osemka 0.0 = bez przyciągania
@export var chart_path: String = "res://charts/unity.json"

const LANE_COUNT = 4
const LANE_KEYS = ["lane0", "lane1", "lane2", "lane3"]
const TILE_SCRIPT_MARGIN := 8.0

@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var hit_lane: Marker2D = $HitLane
@onready var notes_container: Node2D = $NotesContainer


var chart_notes: Array = []
var recorded_notes: Array = []
var next_spawn_index: int = 0
var active_tiles: Array = []
var lane_centers: Array[float] = []

# wartości torów używane w grze
var _spacing: float = 200.0
var _lane_w: float = 190.0
var _tile_w: float = 100.0

var score: int = 0
var combo: int = 0
var song_started: bool = false

var flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var hit_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var hit_flash_color: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]

const GradesHud = preload("res://skrypty/grades.gd")
var hud: Control
var score_label: Label
var score_tween: Tween

func _ready() -> void:
	_apply_selected_song()
	_setup_lanes()
	_setup_hud()
	queue_redraw()
	if record_mode:
		_load_existing_chart_if_present()
		music_player.pitch_scale = record_pitch_scale
	else:
		_load_chart()
		music_player.pitch_scale = 1.0


	music_player.play()
	song_started = true

func _setup_hud() -> void:
	hud = GradesHud.new()
	$CanvasLayer.add_child(hud)
	hud.setup(lane_centers[0] - _lane_w / 2.0, get_viewport_rect().size.y * 0.35)

	# napis z punktami w prawym pasku 
	var screen = get_viewport_rect().size
	var right_edge = lane_centers[LANE_COUNT - 1] + _lane_w / 2.0
	var panel_w = screen.x - right_edge

	score_label = Label.new()
	var s = LabelSettings.new()
	s.font_size = 40
	s.font_color = score_color
	s.shadow_size = 10
	s.shadow_color = Color(score_color, 0.7)
	s.shadow_offset = Vector2.ZERO
	score_label.label_settings = s
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.custom_minimum_size = Vector2(panel_w, 0.0)
	score_label.position = Vector2(right_edge, screen.y * 0.35)
	$CanvasLayer.add_child(score_label)
	_update_score_label()

func _setup_lanes() -> void:
	var viewport_width = get_viewport_rect().size.x

	_spacing = lane_spacing
	_lane_w = _spacing
	_tile_w = tile_width

	# całkowita szerokość czyli odległości między skrajnymi środkami + szerokość jednego toru
	var total_width = _spacing * (LANE_COUNT - 1) + _lane_w
	if auto_fit_to_screen and total_width > viewport_width:
		var k = viewport_width / total_width
		_spacing *= k
		_lane_w *= k
		_tile_w *= k
		total_width = viewport_width

	var start_x = (viewport_width - total_width) / 2.0 + _lane_w / 2.0

	lane_centers.clear()
	for i in range(LANE_COUNT):
		lane_centers.append(start_x + i * _spacing)

func _load_existing_chart_if_present() -> void:
	if FileAccess.file_exists(chart_path):
		var file = FileAccess.open(chart_path, FileAccess.READ)
		if file:
			var parsed = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY and parsed.has("notes"):
				recorded_notes = parsed["notes"].duplicate(true)

func _load_chart() -> void:
	var beat_duration = 60.0 / bpm
	chart_notes.clear()

	if FileAccess.file_exists(chart_path):
		var file = FileAccess.open(chart_path, FileAccess.READ)
		if file:
			var parsed = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY and parsed.has("notes"):
				for item in parsed["notes"]:
					if item.has("beat") and item.has("lane"):
						chart_notes.append({
							"time": float(item["beat"]) * beat_duration,
							"lane": int(item["lane"])
						})

	if chart_notes.is_empty():
		var fallback_beats = [
			{"beat": 2.0, "lane": 0},
			{"beat": 2.5, "lane": 1},
			{"beat": 3.0, "lane": 2},
			{"beat": 3.5, "lane": 3},
			{"beat": 4.0, "lane": 1},
			{"beat": 4.5, "lane": 2},
		]
		for item in fallback_beats:
			chart_notes.append({
				"time": float(item["beat"]) * beat_duration,
				"lane": int(item["lane"])
			})

	chart_notes.sort_custom(func(a, b): return a["time"] < b["time"])

func _get_song_time() -> float:
	if not music_player.playing:
		return 0.0
	return music_player.get_playback_position() + AudioServer.get_time_since_last_mix()

func _process(delta: float) -> void:
	# wygaszanie blysku torow + odswiezenie rysowania
	for i in range(LANE_COUNT):
		flash[i] = max(0.0, flash[i] - delta * flash_speed)
		hit_flash[i] = max(0.0, hit_flash[i] - delta * hit_flash_speed)
	queue_redraw()

	if not song_started:
		return

	var song_time = _get_song_time()

	if record_mode:
		for tile in active_tiles:
			if is_instance_valid(tile):
				tile.update_position(song_time)
		return

	while next_spawn_index < chart_notes.size():
		var note_data = chart_notes[next_spawn_index]
		if note_data["time"] - song_time <= approach_time:
			_spawn_tile(note_data["lane"], note_data["time"])
			next_spawn_index += 1
		else:
			break

	for i in range(active_tiles.size() - 1, -1, -1):
		var tile = active_tiles[i]
		if not is_instance_valid(tile):
			active_tiles.remove_at(i)
			continue

		tile.update_position(song_time)

		if not tile.is_hit and (song_time - tile.target_time) > miss_window:
			_register_miss(tile)
			active_tiles.remove_at(i)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(GameState.select_scene)
		return
	
	var song_time = _get_song_time()

	if record_mode:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
			_save_recorded_chart()
			return

		for lane_idx in range(LANE_COUNT):
			if event.is_action_pressed(LANE_KEYS[lane_idx]):
				flash[lane_idx] = 1.0
				_record_note(lane_idx, song_time)
		return

	for lane_idx in range(LANE_COUNT):
		if event.is_action_pressed(LANE_KEYS[lane_idx]):
			flash[lane_idx] = 1.0
			_try_hit_lane(lane_idx, song_time)


func _record_note(lane: int, song_time: float) -> void:
	var beat_duration = 60.0 / bpm
	var exact_beat = song_time / beat_duration
	var final_beat = snapped(exact_beat, snap_step) if snap_step > 0.0 else exact_beat

	recorded_notes.append({
		"beat": final_beat,
		"lane": lane
	})
	var target_seconds = final_beat * beat_duration
	_spawn_tile(lane, target_seconds)


func _save_recorded_chart() -> void:
	var dir_global := ProjectSettings.globalize_path(chart_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(dir_global)

	recorded_notes.sort_custom(func(a, b): return a["beat"] < b["beat"])
	var payload = {
		"bpm": bpm,
		"notes": recorded_notes
	}
	var file := FileAccess.open(chart_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()



func _spawn_tile(lane: int, target_time: float) -> void:
	var tile = tile_scene.instantiate()
	notes_container.add_child(tile)
	tile.setup(lane, target_time, lane_centers[lane], hit_lane.position.y, approach_time, _tile_w + TILE_SCRIPT_MARGIN)
	active_tiles.append(tile)

func _try_hit_lane(lane: int, song_time: float) -> void:
	var best_tile = null
	var best_diff: float = INF

	for tile in active_tiles:
		if not is_instance_valid(tile) or tile.is_hit or tile.lane != lane:
			continue
		var diff: float = abs(song_time - tile.target_time)
		if diff <= hit_window and diff < best_diff:
			best_diff = diff
			best_tile = tile

	if best_tile != null:
		best_tile.play_hit()
		active_tiles.erase(best_tile)

		var label_text = "BAD"
		var color = Color("#FF7A00")
		if best_diff <= 0.05:
			label_text = "PERFECT"
			color = Color("#FFF700")
		elif best_diff <= 0.09:
			label_text = "GREAT"
			color = Color("#39FF14")
		elif best_diff <= 0.13:
			label_text = "GOOD"
			color = Color("#2D9BFF")

		# linia trafienia błyska w kolorze oceny w tym torze
		hit_flash[lane] = 1.0
		hit_flash_color[lane] = color

		# bad przeywa combo
		if label_text == "BAD":
			combo = 0
		else:
			combo += 1

		# każde trafienie daje points_per_hit razy mnożnik z combo
		score += points_per_hit * _get_multiplier()
		_update_score_label()
		_pop_score_label()

		hud.show_grades(label_text, color)
		hud.show_combo(combo)


func _register_miss(tile) -> void:
	combo = 0
	_update_score_label()
	hud.show_grades("MISS", Color("#FF1744"))
	hud.show_combo(combo)
	tile.queue_free()


# mnożnik punktów 1x na start za kadze 10 kolejne x
func _get_multiplier() -> int:
	var m := 1 + int(combo / float(max(1, combo_step)))
	if max_multiplier > 0:
		m = min(m, max_multiplier)
	return m

func _update_score_label() -> void:
	score_label.text = "SCORE\n%d\nx%d" % [score, _get_multiplier()]


# rysowanie torów
func _draw() -> void:
	var h := get_viewport_rect().size.y
	for i in range(LANE_COUNT):
		var x := lane_centers[i] - _lane_w / 2.0
		# tło toru
		draw_rect(Rect2(x, 0, _lane_w, h), lane_color)
		# błysk po naciśnięciu klawisza
		if flash[i] > 0.0:
			var c := flash_color
			c.a = flash_alpha * flash[i]
			draw_rect(Rect2(x, 0, _lane_w, h), c)
		# separatory po obu stronach toru
		draw_rect(Rect2(x - separator_width / 2.0, 0, separator_width, h), separator_color)
		draw_rect(Rect2(x + _lane_w - separator_width / 2.0, 0, separator_width, h), separator_color)

	# linia trafienia, błyska w kolorze oceny w torze, w którym trafiłeś
	var line_y = hit_lane.position.y
	var line_left = lane_centers[0] - _lane_w / 2.0
	var strongest = hit_flash.max()
	var base_th = hit_line_height * (1.0 + 0.4 * strongest)
	draw_rect(Rect2(line_left, line_y - base_th / 2.0, _lane_w * LANE_COUNT, base_th), hit_line_color)
	for i in range(LANE_COUNT):
		var f = hit_flash[i]
		if f <= 0.0:
			continue
		var lx = lane_centers[i] - _lane_w / 2.0
		var col = hit_flash_color[i]
		# poświata unosząca się nad linią
		var gh = hit_glow_height * (0.5 + 0.5 * f)
		draw_polygon(
			PackedVector2Array([Vector2(lx, line_y), Vector2(lx + _lane_w, line_y), Vector2(lx + _lane_w, line_y - gh), Vector2(lx, line_y - gh)]),
			PackedColorArray([Color(col, f * 0.5), Color(col, f * 0.5), Color(col, 0.0), Color(col, 0.0)])
		)
		# jaśniejszy, grubszy kawałek linii w kolorze oceny
		var th = hit_line_height * (1.0 + 1.5 * f)
		draw_rect(Rect2(lx, line_y - th / 2.0, _lane_w, th), Color(col, f))





func _apply_selected_song() -> void:
	var song = GameState.current_song
	if song == null:
		return   # scena uruchomiona bezpośrednio tzn zostają wartości z inspektora
	bpm = song.bpm
	chart_path = song.chart_path
	record_mode = GameState.record_mode
	if song.music != null:
		music_player.stream = song.music



# krótkie podskoczenie napisu z punktami po trafieniu
func _pop_score_label() -> void:
	score_label.pivot_offset = score_label.size / 2.0
	if score_tween and score_tween.is_valid():
		score_tween.kill()
	score_label.scale = Vector2.ONE * (1.0 + score_pop_strength)
	score_label.label_settings.shadow_color = Color(score_color, 1.0)
	score_tween = create_tween().set_parallel(true)
	score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	score_tween.tween_property(score_label.label_settings, "shadow_color", Color(score_color, 0.7), 0.25)
