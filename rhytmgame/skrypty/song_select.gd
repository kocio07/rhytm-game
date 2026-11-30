extends Control

@export var songs: Array[SongData] = []
@export var cover_size: float = 220.0
@export var neon_color: Color = Color("#00F0FF")

var record_check: CheckButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	add_child(margin)

	var root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 20)
	margin.add_child(root)

	var title = Label.new()
	title.text = "choose track"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", neon_color)
	root.add_child(title)

	record_check = CheckButton.new()
	record_check.text = "record mode"
	record_check.button_pressed = GameState.record_mode
	root.add_child(record_check)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var grid = GridContainer.new()
	grid.columns = max(1, int((get_viewport_rect().size.x - 60.0) / (cover_size + 20.0)))
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	scroll.add_child(grid)

	for song in songs:
		if song != null:
			grid.add_child(_make_card(song))


func _make_card(song: SongData) -> Control:
	var card = VBoxContainer.new()

	var btn = TextureButton.new()
	btn.custom_minimum_size = Vector2(cover_size, cover_size)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	btn.texture_normal = song.cover if song.cover != null else _placeholder_cover()
	btn.pivot_offset = Vector2(cover_size, cover_size) / 2.0
	btn.pressed.connect(_on_song_pressed.bind(song))
	btn.mouse_entered.connect(_hover.bind(btn, true))
	btn.mouse_exited.connect(_hover.bind(btn, false))
	card.add_child(btn)

	var label = Label.new()
	label.text = song.title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.custom_minimum_size.x = cover_size
	card.add_child(label)

	return card


func _placeholder_cover() -> Texture2D:
	var img = Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(0.15, 0.15, 0.22))
	return ImageTexture.create_from_image(img)


func _hover(btn: Control, on: bool) -> void:
	var tw = create_tween()
	tw.tween_property(btn, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.1)


func _on_song_pressed(song: SongData) -> void:
	GameState.current_song = song
	GameState.record_mode = record_check.button_pressed
	get_tree().change_scene_to_file(GameState.game_scene)
