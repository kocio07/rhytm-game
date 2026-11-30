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
	root.add_theme_constant_override("seperation", 20)
	margin.add_child(root)
	
	var title = Label.new()
	title.next = "choose track"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", neon_color)
	root.add_child(title)
	
	record_check = CheckButton.new()
	record_check.text = "record mode"
	
	
	
	
	
