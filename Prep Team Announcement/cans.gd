extends RefCounted

# A shared lathed mesh with rolled aluminum ends and a pull tab.
static func make(label: Color) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var metal := Color("ccd6e2")
    var ink := Color("171827")
    var profile := [Vector2(0,0),Vector2(.029,0),Vector2(.03,.004),Vector2(.033,.011),
        Vector2(.033,.133),Vector2(.028,.14),Vector2(.029,.143),Vector2(.029,.146),
        Vector2(.026,.146),Vector2(.026,.143),Vector2(0,.143)]
    for i in profile.size()-1:
        for j in 24:
            var a := TAU*j/24.
            for k in [0,1,2,2,1,3]:
                var pt: Vector2 = profile[i+k%2]
                var angle := a + (TAU/24. if k>=2 else 0.)
                var col := metal
                if i==3:
                    col = ink if j%12<5 else label
                st.set_color(col)
                st.add_vertex(Vector3(pt.x*sin(angle),pt.y,pt.x*cos(angle)))
    for k in [0,1,2,2,1,3]:
        st.set_color(ink)
        st.add_vertex(Vector3(-.005+.01*(k%2),.144,-.016 if k<2 else .006))
    # Lightning bolt on each side.
    for side in [0.,PI]:
        for p in [Vector2(.024,.052),Vector2(.023,.005),Vector2(-.025,.005),
                Vector2(.024,-.047),Vector2(-.022,.008),Vector2(.022,.008)]:
            var a: float = side+.65+p.x*4.
            st.set_color(Color("fff99c"))
            st.add_vertex(Vector3(sin(a)*.035,.069+p.y,cos(a)*.035))
    st.generate_normals()
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    mat.metallic = .34
    mat.roughness = .28
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(mat)
    return st.commit()
