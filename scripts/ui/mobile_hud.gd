extends CanvasLayer

const VirtualJoystick = preload("res://scripts/ui/virtual_joystick.gd")

signal movement_changed(value: Vector2)
signal camera_look(delta: Vector2)
signal interact_pressed
signal chat_submitted(message: String)
signal sprint_changed(value: bool)

var root: Control
var chat_line: LineEdit
var camera_finger := -1


func _ready() -> void:
    layer = 5
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root)

    var viewport_size := get_viewport().get_visible_rect().size
    var stick := VirtualJoystick.new()
    stick.position = Vector2(28.0, viewport_size.y - 202.0)
    root.add_child(stick)
    stick.changed.connect(func(value: Vector2) -> void:
        movement_changed.emit(value)
    )

    var interact_button := _make_button("تعامل")
    interact_button.position = Vector2(viewport_size.x - 132.0, viewport_size.y - 174.0)
    root.add_child(interact_button)
    interact_button.pressed.connect(func() -> void:
        interact_pressed.emit()
    )

    var sprint_button := _make_button("دویدن")
    sprint_button.position = Vector2(viewport_size.x - 132.0, viewport_size.y - 92.0)
    root.add_child(sprint_button)
    sprint_button.button_down.connect(func() -> void:
        sprint_changed.emit(true)
    )
    sprint_button.button_up.connect(func() -> void:
        sprint_changed.emit(false)
    )

    chat_line = LineEdit.new()
    chat_line.placeholder_text = "با شهروند صحبت کن..."
    chat_line.position = Vector2(maxf(210.0, viewport_size.x * 0.5 - 210.0), viewport_size.y - 72.0)
    chat_line.size = Vector2(340.0, 52.0)
    chat_line.add_theme_font_size_override("font_size", 18)
    chat_line.add_theme_color_override("font_color", Color("#102d3b"))
    chat_line.add_theme_stylebox_override("normal", _input_style(Color("#edf3ed")))
    root.add_child(chat_line)

    var send_button := _make_button("ارسال")
    send_button.position = chat_line.position + Vector2(348.0, 0.0)
    send_button.custom_minimum_size = Vector2(82.0, 52.0)
    send_button.size = Vector2(82.0, 52.0)
    root.add_child(send_button)
    send_button.pressed.connect(_submit_chat)
    chat_line.text_submitted.connect(func(_text: String) -> void:
        _submit_chat()
    )


func _input(event: InputEvent) -> void:
    var viewport_size := get_viewport().get_visible_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x > viewport_size.x * 0.43 and event.position.y < viewport_size.y - 190.0:
                camera_finger = event.index
        elif event.index == camera_finger:
            camera_finger = -1
    elif event is InputEventScreenDrag and event.index == camera_finger:
        camera_look.emit(event.relative)


func _make_button(caption: String) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(104.0, 58.0)
    button.add_theme_font_size_override("font_size", 18)
    button.add_theme_color_override("font_color", Color("#f4f4e7"))
    button.add_theme_stylebox_override("normal", _button_style(Color("#173d4d")))
    button.add_theme_stylebox_override("hover", _button_style(Color("#245a68")))
    button.add_theme_stylebox_override("pressed", _button_style(Color("#102a36")))
    return button


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("#9ab9ba")
    style.set_border_width_all(1)
    style.set_corner_radius_all(14)
    style.content_margin_left = 10.0
    style.content_margin_right = 10.0
    return style


func _input_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("#46707b")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.content_margin_left = 12.0
    style.content_margin_right = 12.0
    return style


func _submit_chat() -> void:
    var message := chat_line.text.strip_edges()
    if message.is_empty():
        return
    chat_submitted.emit(message)
    chat_line.clear()
