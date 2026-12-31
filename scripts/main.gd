extends Control

const MAP_TEXTURE_PATH := "res://assets/maps/world.svg"
const MIN_ZOOM := 0.65
const MAX_ZOOM := 4.0

var map_view: Control
var map_display: TextureRect
var header: PanelContainer
var zoom_controls: VBoxContainer
var footer_label: Label
var attribution_label: Label
var zoom_level := 1.0
var dragging := false


func _ready() -> void:
    _build_interface()
    get_viewport().size_changed.connect(_on_viewport_resized)
    call_deferred("_fit_map")
    call_deferred("_layout_interface")


func _build_interface() -> void:
    var ocean := ColorRect.new()
    ocean.color = Color("#0b2230")
    ocean.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ocean)

    map_view = Control.new()
    map_view.name = "MapViewport"
    map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_view.clip_contents = true
    map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(map_view)

    map_display = TextureRect.new()
    map_display.name = "WorldMap"
    map_display.texture = load(MAP_TEXTURE_PATH) as Texture2D
    map_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    map_display.stretch_mode = TextureRect.STRETCH_SCALE
    map_display.mouse_filter = Control.MOUSE_FILTER_STOP
    map_display.gui_input.connect(_on_map_gui_input)
    map_view.add_child(map_display)

    header = PanelContainer.new()
    header.name = "Header"
    header.add_theme_stylebox_override("panel", _panel_style(Color("#142f40")))
    add_child(header)

    var header_content := VBoxContainer.new()
    header_content.add_theme_constant_override("separation", 3)
    header.add_child(header_content)

    var title := Label.new()
    title.text = "RAVAAL"
    title.add_theme_font_size_override("font_size", 27)
    title.add_theme_color_override("font_color", Color("#f1f7f8"))
    header_content.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "WORLD MAP  ·  MOBILE + DESKTOP"
    subtitle.add_theme_font_size_override("font_size", 11)
    subtitle.add_theme_color_override("font_color", Color("#a9c1cb"))
    header_content.add_child(subtitle)

    zoom_controls = VBoxContainer.new()
    zoom_controls.add_theme_constant_override("separation", 10)
    add_child(zoom_controls)

    var zoom_in_button := _make_zoom_button("+")
    zoom_in_button.pressed.connect(func() -> void:
        _zoom_by(1.2, map_view.size * 0.5)
    )
    zoom_controls.add_child(zoom_in_button)

    var zoom_out_button := _make_zoom_button("−")
    zoom_out_button.pressed.connect(func() -> void:
        _zoom_by(1.0 / 1.2, map_view.size * 0.5)
    )
    zoom_controls.add_child(zoom_out_button)

    var reset_button := _make_zoom_button("↺")
    reset_button.add_theme_font_size_override("font_size", 25)
    reset_button.pressed.connect(_fit_map)
    zoom_controls.add_child(reset_button)

    footer_label = Label.new()
    footer_label.text = "Drag to move  ·  Scroll / + − to zoom  ·  Touch supported"
    footer_label.add_theme_font_size_override("font_size", 13)
    footer_label.add_theme_color_override("font_color", Color("#d6e6eb"))
    footer_label.add_theme_color_override("font_shadow_color", Color("#07151d"))
    footer_label.add_theme_constant_override("shadow_offset_x", 1)
    footer_label.add_theme_constant_override("shadow_offset_y", 1)
    add_child(footer_label)

    attribution_label = Label.new()
    attribution_label.text = "Map: Menelabs / Natural Earth · CC BY 4.0"
    attribution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    attribution_label.add_theme_font_size_override("font_size", 11)
    attribution_label.add_theme_color_override("font_color", Color("#a9c1cb"))
    add_child(attribution_label)


func _make_zoom_button(button_text: String) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(64, 60)
    button.add_theme_font_size_override("font_size", 30)
    button.add_theme_color_override("font_color", Color("#f1f7f8"))
    button.add_theme_stylebox_override("normal", _panel_style(Color("#193b4d")))
    button.add_theme_stylebox_override("hover", _panel_style(Color("#28566b")))
    button.add_theme_stylebox_override("pressed", _panel_style(Color("#102b3b")))
    return button


func _panel_style(background_color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background_color
    style.border_color = Color("#456878")
    style.set_border_width_all(1)
    style.set_corner_radius_all(14)
    style.content_margin_left = 16.0
    style.content_margin_right = 16.0
    style.content_margin_top = 10.0
    style.content_margin_bottom = 10.0
    return style


func _layout_interface() -> void:
    var viewport_size := get_viewport_rect().size
    if header:
        header.position = Vector2(20, 20)
        header.size = Vector2(310, 88)
    if zoom_controls:
        zoom_controls.position = Vector2(viewport_size.x - 84, viewport_size.y * 0.5 - 100)
    if footer_label:
        footer_label.position = Vector2(20, viewport_size.y - 82)
        footer_label.size = Vector2(maxf(200.0, viewport_size.x - 40.0), 28)
    if attribution_label:
        attribution_label.position = Vector2(18, viewport_size.y - 42)
        attribution_label.size = Vector2(maxf(200.0, viewport_size.x - 36.0), 22)


func _fit_map() -> void:
    if not is_instance_valid(map_view) or not is_instance_valid(map_display):
        return
    var bounds := get_viewport_rect().size
    var map_width := minf(bounds.x * 0.96, bounds.y * 1.92)
    map_width = maxf(map_width, 120.0)
    var map_height := map_width * 0.5005
    map_display.size = Vector2(map_width, map_height)
    map_display.scale = Vector2.ONE
    map_display.position = (bounds - map_display.size) * 0.5
    zoom_level = 1.0


func _zoom_by(factor: float, focus_point: Vector2) -> void:
    if not is_instance_valid(map_display):
        return
    var next_zoom := clampf(zoom_level * factor, MIN_ZOOM, MAX_ZOOM)
    var map_point := (focus_point - map_display.position) / zoom_level
    map_display.scale = Vector2.ONE * next_zoom
    map_display.position = focus_point - map_point * next_zoom
    zoom_level = next_zoom


func _on_map_gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom_by(1.15, map_view.get_local_mouse_position())
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom_by(1.0 / 1.15, map_view.get_local_mouse_position())
    elif event is InputEventMouseMotion and dragging:
        map_display.position += event.relative
    elif event is InputEventScreenTouch:
        dragging = event.pressed
    elif event is InputEventScreenDrag:
        map_display.position += event.relative
    elif event is InputEventMagnifyGesture:
        _zoom_by(event.factor, map_view.size * 0.5)


func _on_viewport_resized() -> void:
    _layout_interface()
    _fit_map()
