extends Node3D

const LandmarkArchitecture = preload("res://scripts/world/landmark_architecture.gd")
const OSM_DATA_PATH := "res://assets/city/isfahan_center_osm.json"
const CENTER_LAT := 32.6575
const CENTER_LON := 51.6775
const METERS_PER_DEGREE := 111320.0


func build_world() -> void:
    _create_ground()
    _build_osm_city()
    var architecture := LandmarkArchitecture.new()
    architecture.build(self)


func _create_ground() -> void:
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(5200.0, 5200.0)
    ground.mesh = plane
    ground.position.y = -0.22
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#bda77f")
    material.roughness = 0.98
    ground.material_override = material
    add_child(ground)


func _build_osm_city() -> void:
    if not FileAccess.file_exists(OSM_DATA_PATH):
        push_warning("Isfahan OSM extract is missing. Run the GitHub Actions import-assets workflow.")
        return

    var file := FileAccess.open(OSM_DATA_PATH, FileAccess.READ)
    if not file:
        push_error("Could not open the Isfahan OSM extract.")
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if not parsed is Dictionary:
        push_error("The Isfahan OSM extract is not valid JSON.")
        return

    var elements: Array = parsed.get("elements", [])
    _build_roads(elements)
    _build_buildings(elements)


func _geo_to_world(latitude: float, longitude: float) -> Vector3:
    var latitude_scale := cos(deg_to_rad(CENTER_LAT))
    var x := (longitude - CENTER_LON) * METERS_PER_DEGREE * latitude_scale
    var z := -(latitude - CENTER_LAT) * METERS_PER_DEGREE
    return Vector3(x, 0.0, z)


func _build_roads(elements: Array) -> void:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var added := 0
    for element in elements:
        var tags: Dictionary = element.get("tags", {})
        if not tags.has("highway"):
            continue
        var geometry: Array = element.get("geometry", [])
        if geometry.size() < 2:
            continue
        var road_class := String(tags.get("highway", "residential"))
        var road_width := _road_width(road_class)
        var road_color := _road_color(road_class)
        for index in range(geometry.size() - 1):
            var p1: Dictionary = geometry[index]
            var p2: Dictionary = geometry[index + 1]
            var a := _geo_to_world(float(p1.get("lat", CENTER_LAT)), float(p1.get("lon", CENTER_LON))) + Vector3(0.0, 0.025, 0.0)
            var b := _geo_to_world(float(p2.get("lat", CENTER_LAT)), float(p2.get("lon", CENTER_LON))) + Vector3(0.0, 0.025, 0.0)
            _append_road_segment(surface, a, b, road_width, road_color)
            added += 1
    if added > 0:
        surface.generate_normals()
        var instance := MeshInstance3D.new()
        instance.name = "OpenStreetMapRoadNetwork"
        instance.mesh = surface.commit()
        var material := StandardMaterial3D.new()
        material.vertex_color_use_as_albedo = true
        material.roughness = 0.96
        instance.material_override = material
        add_child(instance)


func _append_road_segment(surface: SurfaceTool, a: Vector3, b: Vector3, width: float, color: Color) -> void:
    var direction := (b - a).normalized()
    if direction.length_squared() < 0.001:
        return
    var side := Vector3(-direction.z, 0.0, direction.x) * width * 0.5
    var a1 := a + side
    var a2 := a - side
    var b1 := b + side
    var b2 := b - side
    surface.set_color(color)
    surface.add_vertex(a1)
    surface.set_color(color)
    surface.add_vertex(a2)
    surface.set_color(color)
    surface.add_vertex(b2)
    surface.set_color(color)
    surface.add_vertex(a1)
    surface.set_color(color)
    surface.add_vertex(b2)
    surface.set_color(color)
    surface.add_vertex(b1)


func _road_width(road_class: String) -> float:
    match road_class:
        "motorway", "trunk":
            return 16.0
        "primary":
            return 13.0
        "secondary":
            return 10.0
        "tertiary":
            return 8.0
        "residential", "unclassified":
            return 6.5
        "pedestrian", "footway", "path", "steps":
            return 2.4
        _:
            return 4.2


func _road_color(road_class: String) -> Color:
    if road_class in ["pedestrian", "footway", "path", "steps"]:
        return Color("#c5b89e")
    if road_class in ["primary", "secondary", "tertiary"]:
        return Color("#52565a")
    return Color("#68645d")


func _build_buildings(elements: Array) -> void:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var building_count := 0

    for element in elements:
        var tags: Dictionary = element.get("tags", {})
        if not tags.has("building"):
            continue
        var geometry: Array = element.get("geometry", [])
        if geometry.size() < 4:
            continue
        if _is_landmark(tags):
            continue

        var points := PackedVector2Array()
        var valid := true
        for node_data in geometry:
            var point: Vector3 = _geo_to_world(float(node_data.get("lat", CENTER_LAT)), float(node_data.get("lon", CENTER_LON)))
            points.append(Vector2(point.x, point.z))
        if points.size() > 2 and points[0].distance_to(points[points.size() - 1]) < 0.2:
            points.remove_at(points.size() - 1)
        if points.size() < 3:
            continue
        for point in points:
            if absf(point.x) > 2600.0 or absf(point.y) > 2600.0:
                valid = false
                break
        if not valid:
            continue

        var levels := String(tags.get("building:levels", "2")).to_float()
        var height := _parse_height(tags.get("height", ""), maxf(3.6, levels * 3.25))
        var color := _building_color(tags, int(element.get("id", building_count)))
        _append_building(surface, points, 0.0, height, color)
        building_count += 1

    if building_count > 0:
        surface.generate_normals()
        var mesh := surface.commit()
        var instance := MeshInstance3D.new()
        instance.name = "IsfahanBuildingFabric"
        instance.mesh = mesh
        var material := StandardMaterial3D.new()
        material.vertex_color_use_as_albedo = true
        material.roughness = 0.88
        material.metallic = 0.0
        instance.material_override = material
        add_child(instance)

        var body := StaticBody3D.new()
        body.name = "BuildingCollision"
        var collision := CollisionShape3D.new()
        collision.shape = mesh.create_trimesh_shape()
        body.add_child(collision)
        add_child(body)
        print("Built ", building_count, " mapped building footprints from OSM.")


func _append_building(surface: SurfaceTool, points: PackedVector2Array, base_y: float, height: float, color: Color) -> void:
    var size := points.size()
    for index in range(size):
        var current := points[index]
        var next := points[(index + 1) % size]
        var bottom_a := Vector3(current.x, base_y, current.y)
        var bottom_b := Vector3(next.x, base_y, next.y)
        var top_a := Vector3(current.x, base_y + height, current.y)
        var top_b := Vector3(next.x, base_y + height, next.y)
        surface.set_color(color)
        surface.add_vertex(bottom_a)
        surface.set_color(color)
        surface.add_vertex(top_a)
        surface.set_color(color)
        surface.add_vertex(top_b)
        surface.set_color(color)
        surface.add_vertex(bottom_a)
        surface.set_color(color)
        surface.add_vertex(top_b)
        surface.set_color(color)
        surface.add_vertex(bottom_b)

    var triangles := Geometry2D.triangulate_polygon(points)
    for index in range(0, triangles.size(), 3):
        var p0: Vector2 = points[triangles[index]]
        var p1: Vector2 = points[triangles[index + 1]]
        var p2: Vector2 = points[triangles[index + 2]]
        surface.set_color(color.lightened(0.06))
        surface.add_vertex(Vector3(p0.x, base_y + height, p0.y))
        surface.set_color(color.lightened(0.06))
        surface.add_vertex(Vector3(p2.x, base_y + height, p2.y))
        surface.set_color(color.lightened(0.06))
        surface.add_vertex(Vector3(p1.x, base_y + height, p1.y))


func _parse_height(value: Variant, fallback: float) -> float:
    var number := String(value).replace("m", "").strip_edges().to_float()
    return clampf(number if number > 0.5 else fallback, 3.0, 46.0)


func _building_color(tags: Dictionary, seed_value: int) -> Color:
    var use := String(tags.get("building", "yes"))
    if use.contains("religious") or use == "mosque":
        return Color("#c6ac83")
    if use.contains("commercial") or tags.has("shop"):
        return Color("#b98f68")
    if use.contains("industrial"):
        return Color("#887d70")
    var palette := [Color("#c8b18c"), Color("#d5c2a0"), Color("#b98f70"), Color("#d1b995"), Color("#a97f63")]
    return palette[absi(seed_value) % palette.size()]


func _is_landmark(tags: Dictionary) -> bool:
    var name := String(tags.get("name", "")).to_lower()
    return name.contains("naqshe jahan") or name.contains("naqsh-e jahan") or name.contains("imam mosque") or name.contains("sheikh lotfollah") or name.contains("ali qapu") or name.contains("qeysarieh")
