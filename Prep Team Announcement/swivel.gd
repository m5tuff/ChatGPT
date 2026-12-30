extends Node3D
# All dimensions in the unscaled monitor's local coordinates.
const CENTER:=Vector3(0,.409,-.178)
const LIFT:=.068
var pivot:=Node3D.new()
var glass:=MeshInstance3D.new()
var upright:StandardMaterial3D
var motion:Tween
var target:=90.

func setup(parts:Dictionary):
    var stand:=MeshInstance3D.new()
    var fixed:=ArrayMesh.new()
    var moving:=ArrayMesh.new()
    var src:Mesh=parts.SideDisplay
    for i in src.get_surface_count():
        var mat:=src.surface_get_material(i)
        var dest:=fixed if mat.resource_name=="Aluminium" else moving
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
    shell.mesh=moving
    pivot.add_child(shell)
    pivot.add_child(glass)
    shell.position=-CENTER
    glass.position=-CENTER
    glass.mesh=parts.SideScreenmailbox
    upright=glass.mesh.surface_get_material(0).duplicate()
    upright.albedo_texture=portrait_inbox(upright.albedo_texture,parts.SideScreenprojectdesk.surface_get_material(0).albedo_texture)
    set_angle(target)

# Stack the existing inbox and weekly report, dropping the navigation rail.
func portrait_inbox(mail:Texture2D,report:Texture2D)->Texture2D:
    var page:=Image.create(675,1200,false,Image.FORMAT_RGBA8)
    page.fill(Color("e6edfa"))
    for source in [mail,report]:
        var img:Image=source.get_image()
        if img.is_compressed():img.decompress()
        img.convert(Image.FORMAT_RGBA8)
        if source==mail:
            page.blit_rect(img,Rect2i(0,0,500,82),Vector2i.ZERO)
            page.blit_rect(img,Rect2i(1025,0,175,82),Vector2i(500,0))
            var rows:=img.get_region(Rect2i(319,83,867,592))
            rows.resize(675,550,Image.INTERPOLATE_LANCZOS)
            page.blit_rect(rows,Rect2i(0,0,675,550),Vector2i(0,82))
        else:
            img.resize(675,560,Image.INTERPOLATE_LANCZOS)
            page.blit_rect(img,Rect2i(0,0,675,560),Vector2i(0,640))
    page.rotate_90(CLOCKWISE)
    page.generate_mipmaps()
    return ImageTexture.create_from_image(page)

func set_angle(degrees:float):
    pivot.rotation_degrees.z=degrees
    glass.material_override=upright if degrees>=45. else null

func scroll(camera:Camera3D,step:float):
    var ray:=pivot.global_basis.inverse()*(-camera.global_basis.z)
    var eye:=pivot.to_local(camera.global_position)
    if ray.z>=-.001 or eye.z<=0:return
    var point:=eye-ray*(eye.z/ray.z)
    if absf(point.x)>.38 or absf(point.y)>.23:return
    target=clampf(target+step,0.,90.)
    if motion:motion.kill()
    motion=create_tween()
    motion.tween_method(set_angle,pivot.rotation_degrees.z,target,.16).set_trans(Tween.TRANS_SINE)
