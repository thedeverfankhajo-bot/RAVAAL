extends Control

signal changed(value: Vector2)

var finger_index := -1
var knob := Vector2.ZERO
var active := false


func _ready() -> void:
    custom_minimum_size = Vector2(176.0, 176.0)
    mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, 76.0, Color(0.025, 0.07, 0.11, 0.42))
    draw_arc(center, 76.0, 0.0, TAU, 64, Color(0.72, 0.85, 0.88, 0.52), 3.0, true)
    var displacement := knob if active else Vector2.ZERO
    draw_circle(center + displacement, 35.0, Color(0.77, 0.89, 0.88, 0.8))
    draw_arc(center + displacement, 35.0, 0.0, TAU, 40, Color("#e9f3ef"), 2.0, true)


func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and finger_index == -1:
            finger_index = event.index
            active = true
            _update_knob(event.position)
        elif not event.pressed and event.index == finger_index:
            finger_index = -1
            active = false
            knob = Vector2.ZERO
            changed.emit(Vector2.ZERO)
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == finger_index:
        _update_knob(event.position)


func _update_knob(pointer: Vector2) -> void:
    var delta := pointer - size * 0.5
    knob = delta.limit_length(56.0)
    var value := Vector2(knob.x / 56.0, -knob.y / 56.0)
    changed.emit(value.limit_length(1.0))
    queue_redraw()
