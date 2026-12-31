extends CharacterBody3D

const GRAVITY := 18.0
const WALK_SPEED := 4.1
const RUN_SPEED := 6.6
const LOOK_SENSITIVITY := 0.0032

var move_input := Vector2.ZERO
var sprinting := false
var yaw := 0.0
var pitch := -0.22
var camera_pivot: Node3D
var camera: Camera3D


func _ready() -> void:
    add_to_group("player")
    floor_max_angle = deg_to_rad(48.0)

    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.72
    collision.shape = capsule
    collision.position.y = 0.86
    add_child(collision)

    var body_mesh := MeshInstance3D.new()
    var capsule_mesh := CapsuleMesh.new()
    capsule_mesh.radius = 0.34
    capsule_mesh.height = 1.62
    body_mesh.mesh = capsule_mesh
    body_mesh.position.y = 0.84
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = Color("#244e67")
    body_material.roughness = 0.72
    body_mesh.material_override = body_material
    add_child(body_mesh)

    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0.0, 1.48, 0.0)
    add_child(camera_pivot)

    camera = Camera3D.new()
    camera.position = Vector3(0.0, 1.1, 5.8)
    camera.rotation_degrees.x = -8.0
    camera.current = true
    camera.fov = 66.0
    camera_pivot.add_child(camera)
    _apply_camera_rotation()


func set_move_input(value: Vector2) -> void:
    move_input = value.limit_length(1.0)


func set_sprinting(value: bool) -> void:
    sprinting = value


func add_look_input(delta: Vector2) -> void:
    yaw -= delta.x * LOOK_SENSITIVITY
    pitch = clampf(pitch - delta.y * LOOK_SENSITIVITY, -0.72, 0.2)
    _apply_camera_rotation()


func _apply_camera_rotation() -> void:
    rotation.y = yaw
    camera_pivot.rotation.x = pitch


func _physics_process(delta: float) -> void:
    var forward := -global_basis.z
    var right := global_basis.x
    forward.y = 0.0
    right.y = 0.0
    var direction := (right.normalized() * move_input.x + forward.normalized() * move_input.y).normalized()
    var speed := RUN_SPEED if sprinting else WALK_SPEED

    velocity.x = move_toward(velocity.x, direction.x * speed, 17.0 * delta)
    velocity.z = move_toward(velocity.z, direction.z * speed, 17.0 * delta)

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif velocity.y < 0.0:
        velocity.y = -0.2

    if direction.length_squared() > 0.04:
        var target_yaw := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, 6.0 * delta)
        yaw = rotation.y

    move_and_slide()
