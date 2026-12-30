extends RefCounted

const HEIGHT:=.404
const WIDTH:=HEIGHT*21./9.
const FACTOR:=WIDTH/.644

static func build(parts:Dictionary)->void:
    for key in ["Display","Screenmailbox","Screenprojectdesk","OffScreenmailbox"]:
        var src:Mesh=parts[key]
        var mesh:=ArrayMesh.new()
        for i in src.get_surface_count():
            var a:=src.surface_get_arrays(i)
            var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
            for j in v.size():
                if key!="Display":
                    v[j].x*=FACTOR
                elif absf(v[j].x)>.20:
                    v[j].x+=signf(v[j].x)*(WIDTH-.644)*.5
            a[Mesh.ARRAY_VERTEX]=v
            for c in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):a[c]=null
            mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
            mesh.surface_set_material(i,src.surface_get_material(i))
        parts[key]=mesh
