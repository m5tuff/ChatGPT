extends RefCounted

static func apply(mesh:Mesh):
    for i in mesh.get_surface_count():
        var mat:=mesh.surface_get_material(i) as StandardMaterial3D
        if not mat:continue
        var key:=mat.resource_name.get_slice(".",0)
        if key=="American walnut":
            var wood:=ShaderMaterial.new()
            wood.shader=preload("res://walnut.gdshader")
            wood.set_shader_parameter("grain",mat.albedo_texture)
            mesh.surface_set_material(i,wood)
            continue
        match key:
            "Rubber","Graphite keys","Aluminium","Calfskin","Ivory glaze","Satin brass","Brass","Desk leather":
                mat.roughness=.38 if key!="Ivory glaze" else .22
                mat.rim_enabled=true
                mat.rim=.21 if key!="Ivory glaze" else .11
                mat.rim_tint=.54
                if key=="Rubber":mat.albedo_color=Color("22202a")
                if key=="Aluminium":
                    mat.albedo_color=Color("605b61")
                    mat.metallic=.42
                if key in ["Brass","Satin brass"]:mat.metallic=.54
            "MI_Books":
                mat.metallic=0.
                mat.roughness=.61
            "Paper","Ivory","Task list":
                mat.albedo_color=Color("eee3d7")
                mat.metallic=0.
                mat.roughness=.88
