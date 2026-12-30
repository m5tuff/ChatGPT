extends RefCounted

const HEIGHT:=.404
const WIDTH:=HEIGHT*21./9.
const SHIFT:=.19
const LEFT:=[1,4,7,9,12,15,16,20,22,25,27,29,33,35,38,41,48]
const SINGLE:=[0,10,17,32,39,44,46,50]

# The imported model has its pivot at the desktop centre, behind the glass
# in local depth. Rotate around the panel instead and keep both stands on the desk.
static func secondary(side:int,desk_height:float)->Transform3D:
    var basis:=Basis(Vector3.UP,-side*.30).scaled(Vector3.ONE*.81)
    return Transform3D(basis,Vector3(side*.631,desk_height+.409*.81,-.184)-basis*Vector3(0,.409,-.178))

static func build(parts:Dictionary)->void:
    for key in ["Display","Screenmailbox","Screenprojectdesk","OffScreenmailbox"]:
        var src:Mesh=parts[key]
        for format in ["Side",""]:
            var width:=HEIGHT*16./9. if format=="Side" else WIDTH
            var mesh:=ArrayMesh.new()
            for i in src.get_surface_count():
                var a:=src.surface_get_arrays(i)
                var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
                for j in v.size():
                    if key!="Display":
                        v[j].x*=width/.644
                    elif absf(v[j].x)>.20:
                        v[j].x+=signf(v[j].x)*(width-.644)*.5
                a[Mesh.ARRAY_VERTEX]=v
                for c in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):a[c]=null
                mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
                mesh.surface_set_material(i,src.surface_get_material(i))
            parts[format+key]=mesh
