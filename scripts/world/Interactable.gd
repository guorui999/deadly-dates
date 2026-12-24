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

	# 1. 2.5D 道具透视椭圆接触投影与聚焦暖光底晕
	if is_focused:
		draw_circle(Vector2(0, -14), 26.0 + sin(_pulse * 1.8) * 3.0, Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.18))
	var sh_pts := PackedVector2Array()
	for i: int in range(16):
		var a: float = float(i) / 16.0 * TAU
		sh_pts.append(Vector2(cos(a) * 18.0, sin(a) * 6.5 + 2.0))
	draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.36))

	# 2. 2.5D 手绘场景实体小道具绘制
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

const PROP_ATLAS_CELL := 128.0
const PROP_ATLAS_INDEX := {
	"coffee":   0,
	"mop":      1,
	"laptop":   2,
	"medical":  3,
	"wine":     4,
	"tape":     5,
	"talisman": 6,
	"docs":     7,
	"tea":      8,
	"water":    9,
	"key":      10,
	"clapper":  11,
	"collar":   12,
	"mirror":   13,
	"photo":    14,
	"contract": 15,
}

func _resolve_prop_key(id_l: String) -> String:
	if "coffee" in id_l: return "coffee"
	if "broom" in id_l or "mop" in id_l: return "mop"
	if "computer" in id_l or "usb" in id_l or "hack" in id_l: return "laptop"
	if "bandage" in id_l or "cook" in id_l or "medical" in id_l: return "medical"
	if "wine" in id_l or "bar" in id_l or "drink" in id_l: return "wine"
	if "tape" in id_l or "audio" in id_l or "record" in id_l: return "tape"
	if "seal" in id_l or "talisman" in id_l: return "talisman"
	if "draft" in id_l or "monitor" in id_l or "flyer" in id_l: return "docs"
	if "tea" in id_l: return "tea"
	if "water" in id_l: return "water"
	if "cab_" in id_l or "drawer" in id_l or "key" in id_l: return "key"
	if "playback" in id_l: return "clapper"
	if "collar" in id_l: return "collar"
	if "silver_mirror" in id_l or "antique_mirror" in id_l or ("mirror" in id_l and not ("truth_mirror" in id_l or "fight_mirror" in id_l)): return "mirror"
	if "protect_photo" in id_l or "photo" in id_l: return "photo"
	if "pay_debt" in id_l or "jifei_hall" in id_l or "contract" in id_l: return "contract"
	return ""

func _draw_prop_visual() -> void:
	var id_l: String = interact_id.to_lower()
	if "door_crack" in id_l:
		draw_rect(Rect2(-3, -110, 6, 98), Color(1.0, 0.90, 0.64, 0.22 + 0.12 * sin(_pulse)))
		return
	if "truth_mirror" in id_l or "fight_mirror" in id_l:
		draw_circle(Vector2(0, -40), 20.0 + sin(_pulse * 2.2) * 4.5, Color(0.98, 0.36, 0.38, 0.26))
		draw_circle(Vector2(0, -40), 10.0, Color(1.0, 0.86, 0.56, 0.38))
		return

	var key: String = _resolve_prop_key(id_l)
	if key != "":
		var atlas: Texture2D = GameAssets.get_prop("props_atlas")
		if atlas != null and PROP_ATLAS_INDEX.has(key):
			var idx: int = int(PROP_ATLAS_INDEX[key])
			var col: int = idx % 4
			var row: int = idx / 4
			var src := Rect2(float(col) * PROP_ATLAS_CELL, float(row) * PROP_ATLAS_CELL, PROP_ATLAS_CELL, PROP_ATLAS_CELL)
			var sz: float = 64.0 if key == "mop" else (50.0 if key in ["laptop", "docs", "photo", "contract", "medical", "clapper"] else 46.0)
			draw_texture_rect_region(atlas, Rect2(-sz * 0.5, -sz + 4.0, sz, sz), src)
			if key == "coffee" or key == "tea":
				draw_line(Vector2(-3, -sz + 2.0), Vector2(-1 + sin(_pulse) * 2.0, -sz - 7.0), Color(0.94, 0.95, 0.98, 0.42), 1.4, true)
				draw_line(Vector2(3, -sz + 2.0), Vector2(5 - sin(_pulse) * 2.0, -sz - 9.0), Color(0.94, 0.95, 0.98, 0.36), 1.3, true)
			return

	# 后备矢量绘制（仅在图集尚未加载时使用）
	if "coffee" in id_l:
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -24), Vector2(9, -24), Vector2(7, 0), Vector2(-7, 0)]), Color(0.92, 0.90, 0.86))
		draw_rect(Rect2(-10, -28, 20, 5), Color(0.20, 0.18, 0.20))
		draw_rect(Rect2(-8, -16, 16, 8), Color(0.56, 0.38, 0.24))

func fire(is_secondary: bool = false) -> void:
	if not enabled:
		return
	if is_secondary and prompt_secondary == "":
		return
	AudioManager.play_sfx("interact")
	triggered.emit(interact_id, is_secondary)
