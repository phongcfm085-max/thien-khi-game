@tool
extends Node2D
## Drop this scene into a level and select portal, circle, or impact.
@export_enum("portal", "circle", "impact") var kind = "portal":
	set(value):
		kind = value
		if is_node_ready():
			elapsed = 0.0
			load_frames()
@export var frame_duration = 0.12
@export var display_size = Vector2(96, 112)
var elapsed = 0.0
var frames: Array[Texture2D] = []

func _ready():
	load_frames()

func load_frames():
	frames.clear()
	var folder = "magic_portal_and_world_props" if kind == "portal" else "combat_magic_circle_and_damage_numbers"
	var count = 6 if kind != "circle" else 4
	for i in count:
		var path = "res://assets/sliced/%s/%s_%d.png" % [folder, kind, i]
		frames.append(load(path))
	queue_redraw()

func _process(delta):
	if frames.is_empty():
		load_frames()
	elapsed += delta
	queue_redraw()

func _draw():
	if frames.is_empty():
		return
	var frame = frames[int(elapsed / maxf(frame_duration, 0.02)) % frames.size()]
	if frame:
		draw_texture_rect(frame, Rect2(-display_size * 0.5, display_size), false)
