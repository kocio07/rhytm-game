extends Control


var grade_label: Label
var combo_label: Label
var grade_tween: Tween
var combo_tween: Tween

var center_x: float = 0.0
var base_y: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_label = _make_label(48)
	combo_label = _make_label(32)
	add_child(grade_label)
	add_child(combo_label)


## panel_width: szerokość lewego paska (od krawędzi okna do początku pierwszego toru)
## y: pozycja pionowa napisu oceny
func setup(panel_width: float, y: float) -> void:
	center_x = panel_width / 2.0
	base_y = y


func show_grades(text: String, color: Color) -> void:
	_place(grade_label, text, base_y)
	grade_label.label_settings.font_color = color
	grade_label.modulate.a = 1.0
	grade_label.scale = Vector2(1.4, 1.4)
	if grade_tween and grade_tween.is_valid():
		grade_tween.kill()
	grade_tween = create_tween()
	grade_tween.tween_property(grade_label, "scale", Vector2.ONE, 0.12)
	grade_tween.tween_interval(0.5)
	grade_tween.tween_property(grade_label, "modulate:a", 0.0, 0.3)


func show_combo(combo: int) -> void:
	if combo < 2:
		combo_label.modulate.a = 0.0
		return
	_place(combo_label, "%d COMBO" % combo, base_y + 80.0)
	combo_label.modulate.a = 1.0
	combo_label.scale = Vector2(1.25, 1.25)
	if combo_tween and combo_tween.is_valid():
		combo_tween.kill()
	combo_tween = create_tween()
	combo_tween.tween_property(combo_label, "scale", Vector2.ONE, 0.1)


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font_size = font_size
	s.outline_size = 8
	s.outline_color = Color.BLACK
	l.label_settings = s
	l.modulate.a = 0.0
	return l


# ustawia tekst i centruje etykietę w lewym pasku
func _place(l: Label, text: String, y: float) -> void:
	l.text = text
	l.reset_size()
	l.position = Vector2(center_x - l.size.x / 2.0, y)
	l.pivot_offset = l.size / 2.0
