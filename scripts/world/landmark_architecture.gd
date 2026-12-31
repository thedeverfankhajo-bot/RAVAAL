extends RefCounted

const TILE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 tile_dark : source_color = vec3(0.015, 0.30, 0.38);
uniform vec3 tile_light : source_color = vec3(0.04, 0.66, 0.69);
uniform float repeat_u = 18.0;
uniform float repeat_v = 10.0;
void fragment() {
    vec2 p = UV * vec2(repeat_u, repeat_v);
    vec2 cell = fract(p);
    vec2 centered = abs(cell - vec2(0.5));
    float diamond = centered.x + centered.y;
    float star = step(0.24, 0.34 + 0.12 * sin((p.x + p.y) * 6.2831));
    float grout = smoothstep(0.46, 0.49, max(centered.x, centered.y));
    float motif = step(0.38, diamond) * star;
    vec3 color = mix(tile_dark, tile_light, motif);
    color = mix(color, vec3(0.012, 0.14, 0.19), grout * 0.45);
    ALBEDO = color;
    ROUGHNESS = 0.48;
    METALLIC = 0.03;
}
"""

var tile_material: ShaderMaterial
var stone_material: StandardMaterial3D
var brick_material: StandardMaterial3D
var wood_material: StandardMaterial3D
var dark_material: StandardMaterial3D


func build(parent: Node3D) -> void:
    tile_material = ShaderMaterial.new()
    var shader := Shader.new()
    shader.code = TILE_SHADER
    tile_material.shader = shader

    stone_material = _material(Color("#d6bd91"), 0.92)
    brick_material = _material(Color("#b86e4d"), 0.9)
    wood_material = _material(Color("#5b3827"), 0.72)
    dark_material = _material(Color("#17333a"), 0.84)

    _build_square(parent)
    _build_imam_mosque(parent, Vector3(0.0, 0.0, 244.0))
    _build_sheikh_lotfollah(parent, Vector3(76.0, 0.0, -2.0))
    _build_ali_qapu(parent, Vector3(-77.0, 0.0, -2.0))
    _build_qeysarieh_gate(parent, Vector3(0.0, 0.0, -247.0))


func _material(color: Color, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material


func _build_square(parent: Node3D) -> void:
    var plaza := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(154.0, 492.0)
    plaza.mesh = plane
    plaza.position = Vector3(0.0, 0.10, 0.0)
    var plaza_shader := Shader.new()
    plaza_shader.code = """
    shader_type spatial;
    uniform vec3 stone_a : source_color = vec3(0.64, 0.57, 0.44);
    uniform vec3 stone_b : source_color = vec3(0.78, 0.70, 0.56);
    void fragment() {
        vec2 p = UV * 84.0;
        vec2 c = fract(p) - 0.5;
        float grout = step(0.475, max(abs(c.x), abs(c.y)));
        float checker = mod(floor(p.x) + floor(p.y), 2.0);
        ALBEDO = mix(stone_a, stone_b, checker * 0.42);
        ALBEDO = mix(ALBEDO, stone_a * 0.78, grout * 0.42);
        ROUGHNESS = 0.78;
    }
    """
    var plaza_material := ShaderMaterial.new()
    plaza_material.shader = plaza_shader
    plaza.material_override = plaza_material
    parent.add_child(plaza)

    _add_tree_line(parent, -58.0, 38)
    _add_tree_line(parent, 58.0, 38)
    _add_lamp_line(parent, -65.0)
    _add_lamp_line(parent, 65.0)
    _add_fountain(parent, Vector3(0.0, 0.0, 0.0))
    _add_fountain(parent, Vector3(0.0, 0.0, -95.0))
    _add_fountain(parent, Vector3(0.0, 0.0, 95.0))


func _add_tree_line(parent: Node3D, x: float, count: int) -> void:
    var trunk_material := _material(Color("#745036"), 0.95)
    var leaf_material := _material(Color("#43764a"), 0.86)
    for index in range(count):
        var z := -235.0 + float(index) * 12.3
        var trunk := MeshInstance3D.new()
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.22
        cylinder.bottom_radius = 0.30
        cylinder.height = 3.2
        trunk.mesh = cylinder
        trunk.position = Vector3(x, 1.7, z)
        trunk.material_override = trunk_material
        parent.add_child(trunk)

        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 2.0
        crown_mesh.height = 3.4
        crown.mesh = crown_mesh
        crown.position = Vector3(x, 4.0, z)
        crown.material_override = leaf_material
        parent.add_child(crown)


func _add_lamp_line(parent: Node3D, x: float) -> void:
    var pole_material := _material(Color("#263a3b"), 0.55)
    var glow_material := _material(Color("#f5d69a"), 0.26)
    for index in range(15):
        var z := -220.0 + float(index) * 31.0
        var pole := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.07
        mesh.bottom_radius = 0.11
        mesh.height = 5.8
        pole.mesh = mesh
        pole.position = Vector3(x, 2.9, z)
        pole.material_override = pole_material
        parent.add_child(pole)
        var head := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.28
        head.mesh = sphere
        head.position = Vector3(x, 5.9, z)
        head.material_override = glow_material
        parent.add_child(head)


func _add_fountain(parent: Node3D, origin: Vector3) -> void:
    var stone_ring := MeshInstance3D.new()
    var ring_mesh := CylinderMesh.new()
    ring_mesh.top_radius = 8.2
    ring_mesh.bottom_radius = 8.8
    ring_mesh.height = 1.1
    stone_ring.mesh = ring_mesh
    stone_ring.position = origin + Vector3(0.0, 0.7, 0.0)
    stone_ring.material_override = stone_material
    parent.add_child(stone_ring)
    var water := MeshInstance3D.new()
    var water_mesh := CylinderMesh.new()
    water_mesh.top_radius = 7.2
    water_mesh.bottom_radius = 7.2
    water_mesh.height = 0.16
    water.mesh = water_mesh
    water.position = origin + Vector3(0.0, 1.3, 0.0)
    water.material_override = _material(Color("#3d8790"), 0.22)
    parent.add_child(water)
    var center := MeshInstance3D.new()
    var nozzle := CylinderMesh.new()
    nozzle.top_radius = 0.2
    nozzle.bottom_radius = 0.6
    nozzle.height = 2.6
    center.mesh = nozzle
    center.position = origin + Vector3(0.0, 2.5, 0.0)
    center.material_override = tile_material
    parent.add_child(center)


func _build_imam_mosque(parent: Node3D, origin: Vector3) -> void:
    var root := Node3D.new()
    root.name = "Masjed-e-Emam"
    root.position = origin
    parent.add_child(root)
    _box(root, Vector3(0.0, 1.3, 0.0), Vector3(66.0, 2.6, 52.0), stone_material)
    _box(root, Vector3(0.0, 13.0, 8.0), Vector3(54.0, 22.0, 8.0), brick_material)
    _box(root, Vector3(-27.0, 12.0, 0.0), Vector3(7.0, 21.0, 30.0), stone_material)
    _box(root, Vector3(27.0, 12.0, 0.0), Vector3(7.0, 21.0, 30.0), stone_material)
    _iwan(root, Vector3(0.0, 2.6, -13.0), 24.0, 31.0, tile_material)
    _dome(root, Vector3(0.0, 23.0, 13.0), 16.0, 17.0, tile_material)
    _minaret(root, Vector3(-23.0, 0.0, -18.0), 30.0)
    _minaret(root, Vector3(23.0, 0.0, -18.0), 30.0)
    _tile_bands(root, Vector3(0.0, 15.0, 4.2), Vector3(53.0, 1.4, 0.8))
    _add_facade_patterns(root, 54.0, 18.0, -13.0)


func _build_sheikh_lotfollah(parent: Node3D, origin: Vector3) -> void:
    var root := Node3D.new()
    root.name = "SheikhLotfollahMosque"
    root.position = origin
    parent.add_child(root)
    _box(root, Vector3(0.0, 2.0, 0.0), Vector3(40.0, 4.0, 38.0), stone_material)
    _box(root, Vector3(0.0, 12.0, 9.0), Vector3(34.0, 19.0, 24.0), brick_material)
    _iwan(root, Vector3(0.0, 4.0, -8.0), 19.0, 27.0, tile_material)
    _dome(root, Vector3(0.0, 24.0, 11.0), 17.0, 15.0, tile_material)
    _tile_bands(root, Vector3(0.0, 17.0, -3.2), Vector3(33.0, 1.3, 0.8))
    _add_facade_patterns(root, 35.0, 15.0, -8.0)


func _build_ali_qapu(parent: Node3D, origin: Vector3) -> void:
    var root := Node3D.new()
    root.name = "AliQapuPalace"
    root.position = origin
    parent.add_child(root)
    _box(root, Vector3(0.0, 3.5, 0.0), Vector3(42.0, 7.0, 32.0), brick_material)
    _box(root, Vector3(0.0, 11.5, 3.0), Vector3(37.0, 9.0, 27.0), stone_material)
    _box(root, Vector3(0.0, 19.0, 5.0), Vector3(32.0, 8.0, 22.0), brick_material)
    _box(root, Vector3(0.0, 23.6, -10.0), Vector3(43.0, 1.4, 13.0), wood_material)
    for side in [-1.0, -0.5, 0.0, 0.5, 1.0]:
        var column := MeshInstance3D.new()
        var col_mesh := CylinderMesh.new()
        col_mesh.top_radius = 0.42
        col_mesh.bottom_radius = 0.62
        col_mesh.height = 14.0
        column.mesh = col_mesh
        column.position = Vector3(side * 17.0, 16.0, -10.0)
        column.material_override = wood_material
        root.add_child(column)
    _box(root, Vector3(0.0, 27.0, -10.0), Vector3(46.0, 1.0, 15.0), wood_material)
    _box(root, Vector3(0.0, 31.0, 5.0), Vector3(28.0, 5.0, 18.0), stone_material)
    _window_rows(root, 30.0, 14.0)
    _tile_bands(root, Vector3(0.0, 17.0, -13.0), Vector3(36.0, 1.0, 0.6))


func _build_qeysarieh_gate(parent: Node3D, origin: Vector3) -> void:
    var root := Node3D.new()
    root.name = "QeysariehBazaarGate"
    root.position = origin
    parent.add_child(root)
    _box(root, Vector3(0.0, 12.0, 0.0), Vector3(50.0, 24.0, 12.0), brick_material)
    _iwan(root, Vector3(0.0, 0.0, -6.5), 19.0, 25.0, tile_material)
    _box(root, Vector3(-34.0, 7.0, 5.0), Vector3(19.0, 14.0, 20.0), stone_material)
    _box(root, Vector3(34.0, 7.0, 5.0), Vector3(19.0, 14.0, 20.0), stone_material)
    _dome(root, Vector3(0.0, 24.0, 2.0), 11.0, 8.0, tile_material)
    _tile_bands(root, Vector3(0.0, 18.0, -6.8), Vector3(49.0, 1.4, 0.7))
    _add_facade_patterns(root, 49.0, 16.0, -6.0)


func _box(parent: Node3D, position: Vector3, dimensions: Vector3, material: Material) -> void:
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    node.mesh = mesh
    node.position = position
    node.material_override = material
    parent.add_child(node)


func _iwan(parent: Node3D, position: Vector3, width: float, height: float, material: Material) -> void:
    var half := width * 0.5
    var lower_height := height * 0.64
    _box(parent, position + Vector3(-half * 0.67, lower_height * 0.5, 0.0), Vector3(width * 0.34, lower_height, 3.2), stone_material)
    _box(parent, position + Vector3(half * 0.67, lower_height * 0.5, 0.0), Vector3(width * 0.34, lower_height, 3.2), stone_material)
    _box(parent, position + Vector3(0.0, height - 2.5, 0.0), Vector3(width, 5.0, 3.2), material)
    _box(parent, position + Vector3(0.0, height * 0.37, 1.7), Vector3(width * 0.58, height * 0.74, 0.12), dark_material)
    _box(parent, position + Vector3(0.0, 2.0, 0.0), Vector3(width * 0.66, 4.0, 3.0), material)
    _arch_trim(parent, position + Vector3(0.0, 0.0, -1.9), width * 0.64, height * 0.80, material)


func _arch_trim(parent: Node3D, origin: Vector3, width: float, height: float, material: Material) -> void:
    var points := PackedVector3Array()
    var half := width * 0.5
    var spring_height := height * 0.67
    points.append(origin + Vector3(-half, 0.0, 0.0))
    points.append(origin + Vector3(-half, spring_height, 0.0))
    for index in range(13):
        var t := float(index) / 12.0
        var x := lerpf(-half, half, t)
        var arch_y := spring_height + sin(t * PI) * (height - spring_height)
        points.append(origin + Vector3(x, arch_y, 0.0))
    points.append(origin + Vector3(half, 0.0, 0.0))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in range(points.size() - 1):
        _add_colored_triangle(st, points[index], points[index + 1], origin + Vector3(points[index + 1].x, points[index + 1].y, -1.0), Color.WHITE)
        _add_colored_triangle(st, points[index], origin + Vector3(points[index + 1].x, points[index + 1].y, -1.0), origin + Vector3(points[index].x, points[index].y, -1.0), Color.WHITE)
    st.generate_normals()
    var mesh := MeshInstance3D.new()
    mesh.mesh = st.commit()
    mesh.material_override = material
    parent.add_child(mesh)


func _add_colored_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
    st.set_color(color)
    st.add_vertex(a)
    st.set_color(color)
    st.add_vertex(b)
    st.set_color(color)
    st.add_vertex(c)


func _dome(parent: Node3D, center: Vector3, radius: float, height: float, material: Material) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings := 18
    var segments := 56
    for ring in range(rings):
        var t0 := float(ring) / float(rings)
        var t1 := float(ring + 1) / float(rings)
        var r0 := radius * cos(t0 * PI * 0.5)
        var r1 := radius * cos(t1 * PI * 0.5)
        var y0 := height * sin(t0 * PI * 0.5)
        var y1 := height * sin(t1 * PI * 0.5)
        for segment in range(segments):
            var a0 := TAU * float(segment) / float(segments)
            var a1 := TAU * float(segment + 1) / float(segments)
            var p00 := center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
            var p01 := center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
            var p10 := center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
            var p11 := center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
            _triangle(st, p00, p10, p11)
            _triangle(st, p00, p11, p01)
    st.generate_normals()
    var dome := MeshInstance3D.new()
    dome.mesh = st.commit()
    dome.material_override = material
    parent.add_child(dome)

    var finial := MeshInstance3D.new()
    var finial_mesh := SphereMesh.new()
    finial_mesh.radius = 0.9
    finial.mesh = finial_mesh
    finial.position = center + Vector3(0.0, height + 0.8, 0.0)
    finial.material_override = _material(Color("#c79a3d"), 0.28)
    parent.add_child(finial)


func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    st.add_vertex(a)
    st.add_vertex(b)
    st.add_vertex(c)


func _minaret(parent: Node3D, position: Vector3, height: float) -> void:
    var shaft := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.75
    mesh.bottom_radius = 1.45
    mesh.height = height
    shaft.mesh = mesh
    shaft.position = position + Vector3(0.0, height * 0.5, 0.0)
    shaft.material_override = stone_material
    parent.add_child(shaft)
    var balcony := MeshInstance3D.new()
    var balcony_mesh := CylinderMesh.new()
    balcony_mesh.top_radius = 1.85
    balcony_mesh.bottom_radius = 1.85
    balcony_mesh.height = 0.65
    balcony.mesh = balcony_mesh
    balcony.position = position + Vector3(0.0, height * 0.72, 0.0)
    balcony.material_override = tile_material
    parent.add_child(balcony)
    var cap := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = 1.0
    cone.height = 3.1
    cap.mesh = cone
    cap.position = position + Vector3(0.0, height + 1.55, 0.0)
    cap.material_override = tile_material
    parent.add_child(cap)


func _tile_bands(parent: Node3D, position: Vector3, dimensions: Vector3) -> void:
    _box(parent, position, dimensions, tile_material)


func _add_facade_patterns(parent: Node3D, width: float, base_y: float, z: float) -> void:
    for row in range(3):
        for column in range(9):
            var x := -width * 0.39 + float(column) * width * 0.0975
            var y := base_y + float(row) * 4.0
            _box(parent, Vector3(x, y, z - 0.12), Vector3(1.6, 2.2, 0.14), dark_material)
            _box(parent, Vector3(x, y + 1.25, z - 0.20), Vector3(1.9, 0.18, 0.18), tile_material)


func _window_rows(parent: Node3D, width: float, base_y: float) -> void:
    var window_material := _material(Color("#172c36"), 0.35)
    for floor_index in range(3):
        for column_index in range(7):
            var x := -width * 0.42 + float(column_index) * width * 0.14
            var y := base_y + float(floor_index) * 5.2
            _box(parent, Vector3(x, y, -8.8), Vector3(2.1, 3.0, 0.22), window_material)
