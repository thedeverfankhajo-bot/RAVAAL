extends Node3D

var route: Array[Vector3] = []
var target_index := 1
var speed := 5.0
var model_instance: Node3D


func configure(model_path: String, route_points: Array[Vector3], vehicle_speed: float) -> void:
    route = route_points
    speed = vehicle_speed
    var resource := load(model_path)
    if resource is PackedScene:
        model_instance = (resource as PackedScene).instantiate()
        model_instance.scale = Vector3.ONE * 0.82
        add_child(model_instance)
    if not route.is_empty():
        global_position = route[0]


func _physics_process(delta: float) -> void:
    if route.size() < 2:
        return
    var target := route[target_index]
    var direction := target - global_position
    direction.y = 0.0
    if direction.length() < 2.5:
        target_index = (target_index + 1) % route.size()
        return
    direction = direction.normalized()
    global_position += direction * speed * delta
    look_at(global_position + direction, Vector3.UP)
