extends Node3D

const WorldBuilder = preload("res://scripts/world/isfahan_world_builder.gd")
const PlayerController = preload("res://scripts/player/player_controller.gd")
const MobileHUD = preload("res://scripts/ui/mobile_hud.gd")
const NPCDirector = preload("res://scripts/npc/npc_director.gd")
const VehicleDirector = preload("res://scripts/vehicles/vehicle_director.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var npc_director: Node3D
var world: Node3D
var vehicle_director: Node3D
var status_label: Label


func _ready() -> void:
    _configure_lighting()
    world = WorldBuilder.new()
    world.name = "IsfahanWorld"
    add_child(world)
    world.build_world()

    player = PlayerController.new()
    player.name = "Player"
    player.position = Vector3(0.0, 0.4, 38.0)
    add_child(player)

    hud = MobileHUD.new()
    add_child(hud)
    hud.movement_changed.connect(player.set_move_input)
    hud.camera_look.connect(player.add_look_input)
    hud.interact_pressed.connect(_interact_with_nearest_npc)
    hud.chat_submitted.connect(_send_chat_to_nearest_npc)
    hud.sprint_changed.connect(player.set_sprinting)

    npc_director = NPCDirector.new()
    npc_director.name = "NPCDirector"
    add_child(npc_director)
    npc_director.populate(player)

    vehicle_director = VehicleDirector.new()
    vehicle_director.name = "TrafficDirector"
    add_child(vehicle_director)
    vehicle_director.populate()

    _create_status_overlay()


func _configure_lighting() -> void:
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color("#39799a")
    sky_material.sky_horizon_color = Color("#c1d7d8")
    sky_material.ground_bottom_color = Color("#3d352b")
    sky_material.ground_horizon_color = Color("#c1b59c")
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#9bb7c2")
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.environment = env
    add_child(environment)

    var sun := DirectionalLight3D.new()
    sun.name = "IsfahanSun"
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 110.0
    add_child(sun)


func _create_status_overlay() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 9
    add_child(layer)
    status_label = Label.new()
    status_label.position = Vector2(20, 12)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color("#fff1d6"))
    status_label.text = "اصفهان | میدان نقش جهان"
    layer.add_child(status_label)


func _nearest_npc() -> Node3D:
    var nearest: Node3D
    var nearest_distance := 999999.0
    for candidate in get_tree().get_nodes_in_group("isfahan_npc"):
        if not is_instance_valid(candidate):
            continue
        var distance := player.global_position.distance_to(candidate.global_position)
        if distance < nearest_distance:
            nearest = candidate
            nearest_distance = distance
    if nearest_distance > 8.0:
        return null
    return nearest


func _interact_with_nearest_npc() -> void:
    var npc := _nearest_npc()
    if npc:
        npc.interact()


func _send_chat_to_nearest_npc(message: String) -> void:
    var npc := _nearest_npc()
    if npc:
        npc.respond(message)
    elif status_label:
        status_label.text = "برای گفتگو به یکی از شهروندان نزدیک شو."
