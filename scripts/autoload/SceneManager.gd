extends Node

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _is_transitioning: bool = false

func _ready() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)
	add_child(_fade_layer)

func goto_scene(scene_path: String, fade_time: float = 0.45) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, fade_time)
	await tw.finished
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, fade_time)
	await tw2.finished
	_is_transitioning = false

func flash_screen(flash_color: Color = Color(0.75, 0.05, 0.08, 0.6), duration: float = 0.35) -> void:
	_fade_rect.color = flash_color
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, duration)
