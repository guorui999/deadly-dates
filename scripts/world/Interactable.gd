class_name Interactable
extends Node2D

signal triggered(id: String, is_secondary: bool)

@export var interact_id: String = ""
@export var prompt_primary: String = "调查"
@export var prompt_secondary: String = "" # 非空时显示次动作选项
@export var interact_radius: float = 82.0
@export var highlight_color: Color = Color(0.95, 0.84, 0.55)
@export var danger_secondary: bool = false
@export var primary_death_id: int = 0
@export var secondary_death_id: int = 0
@export var enabled: bool = true
@export var completed: bool = false

var is_focused: bool = false
var _pulse: float = 0.0

const INK := Color(0.10, 0.11, 0.15, 0.92)

func _process(delta: float) -> void:
	_pulse += delta * 3.6
	queue_redraw()

func _draw() -> void:
	if not enabled:
		return

	# 1. 道具柔和接触投影与聚焦暖光底晕，确保在精致手绘插画背景上清晰醒目
	if is_focused:
		draw_circle(Vector2(0, -14), 26.0 + sin(_pulse * 1.8) * 3.0, Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.16))
	draw_circle(Vector2(0, 1), 12.0, Color(0.0, 0.0, 0.0, 0.32))

	# 2. 精致场景实体小道具绘制
	_draw_prop_visual()

	# 3. 极简发光菱形交互热点（靠近时高亮脉冲，具体可点击/可按键选项由 HUD 底部毛玻璃浮条统一呈现，完美兼容手机触屏与电脑键鼠）
	var alpha: float = 0.98 if is_focused else (0.24 if completed else 0.64)
	var y_off: float = -78.0 + sin(_pulse) * 3.5
	var col: Color = Color(0.46, 0.88, 0.64, alpha) if completed else Color(highlight_color.r, highlight_color.g, highlight_color.b, alpha)

	var r: float = 8.2 if is_focused else 5.4
	if is_focused:
		draw_circle(Vector2(0, y_off), r + 9.0 + sin(_pulse * 1.6) * 2.5, Color(col.r, col.g, col.b, 0.24))
		draw_circle(Vector2(0, y_off), r + 4.0, Color(col.r, col.g, col.b, 0.34))
	var diamond := PackedVector2Array([
		Vector2(0, y_off - r),
		Vector2(r, y_off),
		Vector2(0, y_off + r),
		Vector2(-r, y_off)
	])
	draw_colored_polygon(diamond, col)
	draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color(0.06, 0.07, 0.10, alpha), 1.4, true)

func _draw_prop_visual() -> void:
	var id_l: String = interact_id.to_lower()
	if "coffee" in id_l:
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -24), Vector2(9, -24), Vector2(7, 0), Vector2(-7, 0)]), Color(0.92, 0.90, 0.86))
		draw_rect(Rect2(-10, -28, 20, 5), Color(0.20, 0.18, 0.20))
		draw_rect(Rect2(-8, -16, 16, 8), Color(0.56, 0.38, 0.24))
		draw_line(Vector2(-3, -32), Vector2(-1 + sin(_pulse) * 2.0, -40), Color(0.90, 0.92, 0.96, 0.45), 1.4, true)
		draw_line(Vector2(3, -32), Vector2(5 - sin(_pulse) * 2.0, -41), Color(0.90, 0.92, 0.96, 0.40), 1.4, true)
	elif "broom" in id_l or "mop" in id_l:
		draw_line(Vector2(-4, -52), Vector2(6, -4), Color(0.72, 0.56, 0.36), 4.2, true)
		draw_rect(Rect2(-2, -10, 18, 10), Color(0.84, 0.82, 0.76))
		draw_rect(Rect2(-2, -10, 18, 10), INK, false, 1.3)
	elif "computer" in id_l or "usb" in id_l or "hack" in id_l:
		draw_rect(Rect2(-15, -24, 30, 18), Color(0.14, 0.22, 0.32))
		draw_rect(Rect2(-15, -24, 30, 18), Color(0.56, 0.82, 0.96), false, 1.5)
		draw_rect(Rect2(-12, -21, 24, 12), Color(0.28, 0.66, 0.88, 0.35 + 0.15 * sin(_pulse)))
		draw_rect(Rect2(-18, -6, 36, 5), Color(0.52, 0.56, 0.62))
	elif "bandage" in id_l or "cook" in id_l or "medical" in id_l:
		draw_rect(Rect2(-14, -20, 28, 18), Color(0.95, 0.96, 0.98))
		draw_rect(Rect2(-14, -20, 28, 18), INK, false, 1.4)
		draw_rect(Rect2(-2, -16, 4, 10), Color(0.88, 0.22, 0.26))
		draw_rect(Rect2(-5, -13, 10, 4), Color(0.88, 0.22, 0.26))
	elif "wine" in id_l or "bar" in id_l or "drink" in id_l:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -26), Vector2(7, -26), Vector2(4, -14), Vector2(-4, -14)]), Color(0.68, 0.14, 0.20, 0.86))
		draw_line(Vector2(0, -14), Vector2(0, -2), Color(0.86, 0.90, 0.94), 1.8)
		draw_line(Vector2(-6, -2), Vector2(6, -2), Color(0.86, 0.90, 0.94), 2.0)
	elif "tape" in id_l or "audio" in id_l or "record" in id_l:
		draw_rect(Rect2(-12, -18, 24, 15), Color(0.22, 0.25, 0.30))
		draw_rect(Rect2(-12, -18, 24, 15), INK, false, 1.4)
		draw_circle(Vector2(-5, -11), 3.0, Color(0.92, 0.78, 0.42))
		draw_circle(Vector2(5, -11), 3.0, Color(0.92, 0.78, 0.42))
	elif "door_crack" in id_l:
		draw_rect(Rect2(-3, -110, 6, 98), Color(1.0, 0.90, 0.64, 0.22 + 0.12 * sin(_pulse)))
	elif "seal" in id_l or "talisman" in id_l:
		draw_rect(Rect2(-8, -32, 16, 30), Color(0.95, 0.82, 0.38))
		draw_rect(Rect2(-8, -32, 16, 30), INK, false, 1.3)
		draw_line(Vector2(0, -28), Vector2(0, -6), Color(0.82, 0.16, 0.18), 2.0)
	elif "draft" in id_l or "monitor" in id_l or "flyer" in id_l:
		draw_rect(Rect2(-14, -12, 28, 12), Color(0.94, 0.92, 0.86))
		draw_rect(Rect2(-12, -16, 26, 12), Color(0.98, 0.96, 0.92))
		draw_rect(Rect2(-12, -16, 26, 12), INK, false, 1.2)
		draw_line(Vector2(-8, -12), Vector2(8, -12), Color(0.76, 0.22, 0.24), 1.4)
		draw_line(Vector2(-8, -8), Vector2(4, -8), Color(0.32, 0.34, 0.38), 1.2)
	elif "tea" in id_l or "water" in id_l:
		var cup_col: Color = Color(0.86, 0.78, 0.66) if "tea" in id_l else Color(0.76, 0.88, 0.96, 0.85)
		draw_rect(Rect2(-7, -18, 14, 18), cup_col)
		draw_rect(Rect2(-7, -18, 14, 18), INK, false, 1.3)
		draw_line(Vector2(-2, -22), Vector2(0 + sin(_pulse) * 2.0, -30), Color(0.95, 0.96, 0.98, 0.45), 1.3, true)
	elif "cab_" in id_l or "drawer" in id_l or "key" in id_l:
		draw_rect(Rect2(-12, -22, 24, 16), Color(0.82, 0.68, 0.44))
		draw_rect(Rect2(-12, -22, 24, 16), INK, false, 1.2)
		draw_circle(Vector2(6, -14), 3.0, Color(0.98, 0.86, 0.42, 0.85))
	elif "playback" in id_l:
		draw_rect(Rect2(-16, -24, 32, 22), Color(0.14, 0.16, 0.20))
		draw_rect(Rect2(-16, -24, 32, 22), Color(0.88, 0.88, 0.92), false, 1.4)
		draw_rect(Rect2(-16, -28, 32, 6), Color(0.92, 0.92, 0.94))
		draw_line(Vector2(-10, -28), Vector2(-4, -22), INK, 2.2)
		draw_line(Vector2(2, -28), Vector2(8, -22), INK, 2.2)
	elif "collar" in id_l:
		draw_rect(Rect2(-14, -14, 28, 14), Color(0.32, 0.10, 0.14))
		draw_rect(Rect2(-14, -14, 28, 14), INK, false, 1.3)
		draw_arc(Vector2(0, -10), 8.0, 0.2, PI - 0.2, 10, Color(0.88, 0.22, 0.28), 2.4, true)
		draw_circle(Vector2(0, -4), 3.2, Color(0.98, 0.88, 0.50))
	elif "silver_mirror" in id_l or "antique_mirror" in id_l or "mirror" in id_l:
		draw_circle(Vector2(0, -22), 11.0, Color(0.84, 0.88, 0.94))
		draw_circle(Vector2(0, -22), 8.5, Color(0.46, 0.62, 0.74))
		draw_circle(Vector2(0, -22), 11.0, INK, false, 1.4)
		draw_line(Vector2(0, -11), Vector2(0, -1), Color(0.82, 0.84, 0.88), 3.2, true)
	elif "protect_photo" in id_l or "photo" in id_l:
		draw_rect(Rect2(-22, -6, 16, 6), Color(0.90, 0.90, 0.92))
		draw_rect(Rect2(8, -5, 16, 5), Color(0.86, 0.86, 0.88))
		draw_rect(Rect2(-10, -20, 20, 18), Color(0.95, 0.94, 0.90))
		draw_rect(Rect2(-10, -20, 20, 18), INK, false, 1.3)
		draw_circle(Vector2(0, -13), 4.0, Color(0.30, 0.32, 0.36))
	elif "pay_debt" in id_l or "jifei_hall" in id_l or "contract" in id_l:
		draw_rect(Rect2(-13, -18, 26, 18), Color(0.96, 0.95, 0.91))
		draw_rect(Rect2(-13, -18, 26, 18), INK, false, 1.3)
		draw_circle(Vector2(6, -6), 3.2, Color(0.86, 0.18, 0.22, 0.85))
		draw_line(Vector2(-8, -13), Vector2(8, -13), Color(0.28, 0.30, 0.36), 1.3)
		draw_line(Vector2(-8, -9), Vector2(3, -9), Color(0.28, 0.30, 0.36), 1.3)
	elif "truth_mirror" in id_l or "fight_mirror" in id_l:
		draw_circle(Vector2(0, -40), 20.0 + sin(_pulse * 2.2) * 4.5, Color(0.98, 0.36, 0.38, 0.26))
		draw_circle(Vector2(0, -40), 10.0, Color(1.0, 0.86, 0.56, 0.38))

func fire(is_secondary: bool = false) -> void:
	if not enabled:
		return
	if is_secondary and prompt_secondary == "":
		return
	AudioManager.play_sfx("interact")
	triggered.emit(interact_id, is_secondary)
