class_name PropOccluder25D
extends Node2D

# 2.5D 纵深实体家具/掩体节点（参与 Y-Sort 前后遮挡）
# 玩家走到物体背后（player.y < self.y）时自然被遮挡，同时物体轻微半透明防丢失视野

@export var prop_name: String = "sofa_25d"
@export var target_width: float = 220.0
@export var half_x: float = 75.0
@export var half_y: float = 24.0
@export var solid: bool = true

var _tex: Texture2D = null
var _fade_alpha: float = 1.0

func _ready() -> void:
	_tex = GameAssets.get_prop(prop_name)
	queue_redraw()

func update_player_occlusion(player_pos: Vector2, delta: float) -> void:
	# 玩家处于该物体正后方且在渲染宽度范围内时，柔和淡出至 0.62 透明度
	var behind: bool = (player_pos.y < position.y - 6.0 and player_pos.y > position.y - 165.0)
	var overlap_x: bool = absf(player_pos.x - position.x) < maxf(half_x, target_width * 0.42)
	var target_a: float = 0.60 if (behind and overlap_x) else 1.0
	if absf(_fade_alpha - target_a) > 0.005:
		_fade_alpha = lerpf(_fade_alpha, target_a, minf(1.0, delta * 9.0))
		modulate.a = _fade_alpha

func _draw() -> void:
	# 2.5D 透视接地阴影
	var pts := PackedVector2Array()
	var rx: float = maxf(half_x * 1.12, target_width * 0.44)
	var ry: float = maxf(half_y * 0.85, 16.0)
	for i: int in range(24):
		var a: float = float(i) / 24.0 * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + 4.0))
	draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.40))

	if _tex != null:
		var tw: float = target_width
		var th: float = tw * float(_tex.get_height()) / maxf(1.0, float(_tex.get_width()))
		draw_texture_rect(_tex, Rect2(-tw * 0.5, -th + half_y * 0.65, tw, th), false)
	else:
		# 轻量矢量后备
		draw_rect(Rect2(-half_x, -half_y * 2.4, half_x * 2.0, half_y * 2.6), Color(0.24, 0.14, 0.16, 0.85))
