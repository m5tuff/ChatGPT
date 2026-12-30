extends Node3D
# All dimensions in the unscaled monitor's local coordinates.
const CENTER:=Vector3(0,.409,-.178)
const LIFT:=.068
var pivot:=Node3D.new()
var glass:=MeshInstance3D.new()
var upright:StandardMaterial3D

func setup(parts:Dictionary):
    var stand:=MeshInstance3D.new()
    var fixed:=ArrayMesh.new()
    var housing:=ArrayMesh.new()
    var src:Mesh=parts.SideDisplay
    for i in src.get_surface_count():
        var mat:=src.surface_get_material(i)
        var dest:=fixed if mat.resource_name=="Aluminium" else housing
        var arrays:=src.surface_get_arrays(i)
        for channel in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):arrays[channel]=null
        if dest==fixed:
            var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
            for j in points.size():
                if points[j].y>.10:points[j].y+=LIFT
            arrays[Mesh.ARRAY_VERTEX]=points
        dest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        dest.surface_set_material(dest.get_surface_count()-1,mat)
    stand.mesh=fixed
    add_child(stand)
    add_child(pivot)
    pivot.position=CENTER+Vector3.UP*LIFT
    var shell:=MeshInstance3D.new()
    shell.mesh=housing
    pivot.add_child(shell)
    pivot.add_child(glass)
    shell.position=-CENTER
    glass.position=-CENTER
    glass.mesh=parts.SideScreenmailbox
    upright=glass.mesh.surface_get_material(0).duplicate()
    pivot.rotation.z=PI/2
    glass.material_override=upright

