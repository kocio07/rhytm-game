extends Node2D

var lane = 0
var target_time = 0.0
var hit_lane: float = 500
var approach_time = 3.0 # how many secs before hit tile will spawn
var spawn_y: float = -100
var is_hit = false

@export var tile_height: float = 110.0

@export_group("hit anim")
# ile particlesów wylatuje przy trafieniu
@export var burst_particles: int = 14
# o ile pikseli rozszerza się obwód
@export var ring_size: float = 50.0

@onready var visual = $ColorRect

var _ring_t: float = -1.0
var _base_color: Color

func setup(p_lane: int, p_target_time: float, p_x: float, p_hit_lane: float, p_approach_time: float, p_width: float) -> void:
	lane = p_lane
	target_time = p_target_time
	hit_lane = p_hit_lane
	approach_time = p_approach_time
	position = Vector2(p_x, spawn_y)

	visual.size = Vector2(p_width - 8.0, tile_height)
	visual.position = -visual.size / 2.0
	visual.pivot_offset = visual.size / 2.0
	_base_color = visual.color

func update_position(song_time: float) -> void:
	var time_remaining: float = target_time - song_time
	
	var progress: float = 1.0 - (time_remaining / approach_time)
	position.y = lerp(spawn_y, hit_lane, progress)


# animacja trafienia, biały błysk, particlesy, obwód i to spłaszczenie
func play_hit() -> void:
	is_hit = true
	_spawn_particles()

	#spłaszczenie
	var punch = create_tween()
	punch.tween_property(visual, "scale", Vector2(1.15, 1.15), 0.04)
	punch.tween_property(visual, "scale", Vector2(1.4, 0.05), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	#błysk na biało
	visual.color = Color.WHITE
	var fx = create_tween().set_parallel(true)
	fx.tween_property(visual, "color", _base_color, 0.12)
	fx.tween_property(visual, "modulate:a", 0.0, 0.14).set_delay(0.06)
	fx.tween_method(_set_ring, 0.0, 1.0, 0.25)
	fx.chain().tween_callback(queue_free)


func _set_ring(t: float) -> void:
	_ring_t = t
	queue_redraw()

#obwód
func _draw() -> void:
	if _ring_t < 0.0 or visual == null:
		return
	var r = Rect2(visual.position, visual.size).grow(_ring_t * ring_size)
	var c = _base_color
	c.a = (1.0 - _ring_t) * 0.9
	draw_rect(r, c, false, 3.0)


# funckaj, która respi particlesy
func _spawn_particles() -> void:
	var p = CPUParticles2D.new()
	var c = _base_color.lerp(Color.WHITE, 0.4)
	var g = Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0))

	p.one_shot = true
	p.amount = burst_particles
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(visual.size.x / 2.0, 4.0)
	p.direction = Vector2(0, -1)
	p.spread = 100.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 400)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color_ramp = g

	get_parent().add_child(p)
	p.global_position = global_position
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
