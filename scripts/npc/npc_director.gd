extends Node3D

const NPCAgent = preload("res://scripts/npc/npc_agent.gd")
const NPC_DIRECTORY := "res://assets/npc/models"
const MAX_ACTIVE_NPCS := 14


func populate(player: Node3D) -> void:
    var files := _list_glb_files(NPC_DIRECTORY)
    if files.is_empty():
        push_warning("NPC models are not imported yet. Run the GitHub Actions asset-import workflow.")
        return

    var order := files.duplicate()
    order.shuffle()
    var count := mini(MAX_ACTIVE_NPCS, order.size())

    for index in range(count):
        var npc := NPCAgent.new()
        npc.name = "IsfahanCitizen_%02d" % index
        add_child(npc)
        var angle := TAU * float(index) / float(maxi(count, 1))
        npc.position = Vector3(cos(angle) * 42.0, 0.0, sin(angle) * 150.0)
        npc.configure(NPC_DIRECTORY.path_join(order[index]), index, player)


func _list_glb_files(directory: String) -> Array[String]:
    var result: Array[String] = []
    if not DirAccess.dir_exists_absolute(directory):
        return result
    for file_name in DirAccess.get_files_at(directory):
        if file_name.to_lower().ends_with(".glb"):
            result.append(file_name)
    result.sort()
    return result
