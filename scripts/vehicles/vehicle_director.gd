extends Node3D

const VehicleAgent = preload("res://scripts/vehicles/vehicle_agent.gd")
const VEHICLE_DIRECTORY := "res://assets/vehicles"
const MAX_ACTIVE_TRAFFIC := 10


func populate() -> void:
    var files: Array[String] = []
    if not DirAccess.dir_exists_absolute(VEHICLE_DIRECTORY):
        push_warning("Vehicle models are not imported yet. Run the GitHub Actions asset-import workflow.")
        return
    for file_name in DirAccess.get_files_at(VEHICLE_DIRECTORY):
        if file_name.to_lower().ends_with(".glb"):
            files.append(file_name)
    files.sort()
    if files.is_empty():
        return

    var route: Array[Vector3] = [
        Vector3(-105.0, 0.18, -280.0),
        Vector3(-105.0, 0.18, 280.0),
        Vector3(105.0, 0.18, 280.0),
        Vector3(105.0, 0.18, -280.0)
    ]
    var rng := RandomNumberGenerator.new()
    rng.seed = 87612
    files.shuffle()

    var count := mini(MAX_ACTIVE_TRAFFIC, files.size())
    for index in range(count):
        var agent := VehicleAgent.new()
        agent.name = "Traffic_%02d" % index
        add_child(agent)
        var shifted_route: Array[Vector3] = []
        for point in route:
            shifted_route.append(point + Vector3(0.0, 0.0, float(index) * 4.0))
        agent.configure(VEHICLE_DIRECTORY.path_join(files[index]), shifted_route, rng.randf_range(3.2, 6.4))
