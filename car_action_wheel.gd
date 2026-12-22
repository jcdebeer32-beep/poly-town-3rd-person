extends Control

const DEAD_ZONE := 22.0
const POINTER_LIMIT := 90.0
var entries: Array = []
var selected := -1
var pointer := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	resized.connect(queue_redraw)

func show_actions(actions: Array) -> void:
	entries = actions
	selected = -1
	pointer = Vector2.ZERO
	visible = true
	queue_redraw()

func move_pointer(motion: Vector2) -> void:
	if entries.is_empty():
		return
	pointer = (pointer + motion).limit_length(POINTER_LIMIT)
	if pointer.length() < DEAD_ZONE:
		selected = -1
	else:
		var step := TAU / entries.size()
		selected = posmod(floori((pointer.angle() + PI / 2 + step / 2) / step), entries.size())
	queue_redraw()

func move_selection(direction: int) -> void:
	if entries.is_empty():
		return
	if selected < 0:
		selected = 0 if direction > 0 else entries.size() - 1
	else:
		selected = posmod(selected + direction, entries.size())
	var angle := -PI / 2 + selected * TAU / entries.size()
	pointer = Vector2(cos(angle), sin(angle)) * POINTER_LIMIT
	queue_redraw()

func selected_action() -> String:
	return str(entries[selected].id) if selected >= 0 and selected < entries.size() else ""

func _draw() -> void:
	if entries.is_empty():
		return
	var center := size * 0.5
	var radius := minf(150.0, minf(size.x, size.y) * 0.24)
	var inner := radius * 0.43
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.06, 0.32))
	var step := TAU / entries.size()
	for i in range(entries.size()):
		var a := -PI / 2 - step / 2 + i * step + 0.025
		var b := a + step - 0.05
		var points := PackedVector2Array()
		for j in range(25):
			var t := lerpf(a, b, float(j) / 24)
			points.append(center + Vector2(cos(t), sin(t)) * radius)
		for j in range(24, -1, -1):
			var t := lerpf(a, b, float(j) / 24)
			points.append(center + Vector2(cos(t), sin(t)) * inner)
		draw_colored_polygon(points, Color("478e9e") if i == selected else Color("253641"))
		var mid := -PI / 2 + i * step
		var label_pos := center + Vector2(cos(mid), sin(mid)) * ((radius + inner) * 0.5)
		draw_string(font, label_pos + Vector2(-65, 6), str(entries[i].label), HORIZONTAL_ALIGNMENT_CENTER, 130, 16, Color.WHITE)
	draw_circle(center, inner - 3, Color("17252e"))
	draw_string(font, center + Vector2(-inner, 5), "CAR", HORIZONTAL_ALIGNMENT_CENTER, inner * 2, 16, Color("b7d9df"))
	if selected >= 0:
		var direction := pointer.normalized()
		draw_line(center + direction * (radius + 3), center + direction * (radius + 15), Color("b7e8ef"), 3, true)
		draw_circle(center + direction * (radius + 17), 4, Color("b7e8ef"))
	draw_string(font, center + Vector2(-240, radius + 40), "Move mouse to select   •   Click / F confirm   •   Esc cancel", HORIZONTAL_ALIGNMENT_CENTER, 480, 15, Color.WHITE)

