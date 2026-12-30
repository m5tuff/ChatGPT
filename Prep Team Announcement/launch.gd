extends CanvasLayer

const ASSETS:=[
    "Office.glb","DeskKit.glb","Workstation.glb","Arm-Low.glb","Headset.glb",
    "coworker.glb","cast/Boss.glb","cast/June.glb","cast/Kit.glb","cast/Leon.glb",
    "cast/Mara.glb","cast/Milo.glb","cast/Nina.glb","cast/Otto.glb","cast/Ravi.glb","main.tscn"
]
var gear:=Node2D.new()
var progress:=ProgressBar.new()
var status:=Label.new()
var button:=Button.new()
var web_shell:=false
var loading:=false

func _ready():
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    web_shell=OS.has_feature("web") and JavaScriptBridge.eval("typeof window.officeReady==='function'")
    if web_shell:
        for unused in [gear,progress,status,button]:unused.free()
        begin.call_deferred()
        return
    var bg:=ColorRect.new()
    bg.color=Color("102731")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var title:=Label.new()
    title.text="Prep Team Announcement"
    title.add_theme_font_size_override("font_size",42)
    title.modulate=Color("fff4db")
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.size=Vector2(1152,70)
    title.position.y=201
    add_child(title)
    button.text="Start"
    button.position=Vector2(481,321)
    button.size=Vector2(190,56)
    button.add_theme_font_size_override("font_size",22)
    var style:=StyleBoxFlat.new()
    style.bg_color=Color("80f2d3")
    style.set_corner_radius_all(12)
    button.add_theme_stylebox_override("normal",style)
    button.add_theme_color_override("font_color",bg.color)
    add_child(button)
    button.pressed.connect(begin)
    gear.position=Vector2(576,320)
    gear.draw.connect(draw_gear)
    add_child(gear)
    progress.position=Vector2(376,369)
    progress.size=Vector2(400,12)
    progress.show_percentage=false
    add_child(progress)
    status.position=Vector2(0,406)
    status.size=Vector2(1152,40)
    status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    add_child(status)
    gear.hide()
    progress.hide()

func draw_gear():
    var gold:=Color("ffcf74")
    for i in 8:
        var axis:=Vector2.RIGHT.rotated(i*TAU/8.)
        gear.draw_line(axis*12,axis*19,gold,6,true)
    gear.draw_arc(Vector2.ZERO,11,0,TAU,48,gold,6,true)

func _process(dt):
    if loading and not web_shell:gear.rotation+=dt*2.7

func report(percent:float,caption:String):
    if web_shell:
        JavaScriptBridge.eval("window.officeProgress(%.2f,%s)"%[percent,JSON.stringify(caption)])
    else:
        progress.value=(percent-40)*100./60.
        status.text=caption+"   %d%%"%int(progress.value)

func step(percent:float,caption:String):
    # Reserve the final quarter for the first real draws, not asset setup.
    report(remap(percent,58.,97.,58.,74.),caption)
    await get_tree().process_frame

func begin():
    if loading:return
    loading=true
    if not web_shell:
        button.hide()
        gear.show()
        progress.show()
    # Hold the resources until the scene references them. Yield between
    # individual imports even on the single-threaded WebGL build.
    var assets:Array[Resource]=[]
    for i in ASSETS.size():
        var label:="Loading office" if i<5 else "Loading team"
        if i==ASSETS.size()-1:label="Loading scene and collision layout"
        report(40.+18.*i/ASSETS.size(),label)
        await get_tree().process_frame
        var asset:=load("res://"+ASSETS[i])
        if not asset:
            report(40,"Could not load "+ASSETS[i]+". Refresh to retry")
            loading=false
            return
        assets.append(asset)
    await step(58.,"Instantiating the office")
    var packed:PackedScene=assets.back()
    var office:=packed.instantiate()
    office.process_mode=Node.PROCESS_MODE_DISABLED
    office.hide()
    office.staged=true
    var ceiling=office.get_node("IndustrialCeiling")
    var quest=office.get_node("Quest")
    ceiling.staged=true
    quest.staged=true
    await step(59.,"Connecting scene nodes")
    get_tree().root.add_child(office)
    await step(60.,"Walls, ventilation and lights")
    await ceiling.initialize(self)
    await office.initialize(self)
    await step(83.,"Setting up the workstation")
    await quest.initialize(self)
    await warm_view(office,quest,ceiling)
    report(100,"Ready")
    office.process_mode=Node.PROCESS_MODE_INHERIT
    get_tree().current_scene=office
    if web_shell:JavaScriptBridge.eval("window.officeReady()")
    queue_free()

# Only alter the camera mask and visual layers. Leave hidden props, physics,
# animation state and shadow settings intact during the staged first draw.
func warm_view(office:Node3D,quest:Node3D,ceiling:Node3D):
    var camera:Camera3D=quest.seat
    var saved_mask:=camera.cull_mask
    var workstations:=ceiling.get_node("Workstations")
    var room:=office.get_node("Office")
    var labels:=["Room and windows","Furniture","Ceiling and lights","Monitors and keyboards",
        "Desk accessories","Plants and books","Coworkers 1 of 2","Coworkers 2 of 2",
        "Player desk and hands"]
    var originals:={}
    var sizes:={}
    report(75.,"Sorting the first view")
    await get_tree().process_frame
    for part in office.find_children("*","GeometryInstance3D",true,false):
        var geometry:=part as GeometryInstance3D
        if not geometry.visible or not (geometry.layers & saved_mask):continue
        var batch:=8
        if room.is_ancestor_of(geometry):
            batch=0 if str(part.name).begins_with("office_") or str(part.name).begins_with("Window") else 1
        elif workstations.is_ancestor_of(geometry):
            var key:=str(part.name).get_slice("_",0)
            if key in ["Display","Input","Shell","SideDisplay","PenMount"] or "Screen" in key:batch=3
            elif key in ["Palm","Sprout","Canopy","Books","Volume","Succulent","Tower","Basket"]:batch=5
            else:batch=4
        elif ceiling.is_ancestor_of(geometry):
            batch=2
        else:
            var ancestor:=part.get_parent()
            while ancestor!=null and ancestor!=quest and ancestor!=office:
                if ancestor.get_parent()==quest and ancestor in quest.people:
                    batch=6 if quest.people.find(ancestor)%2==0 else 7
                    break
                ancestor=ancestor.get_parent()
        originals[geometry]=geometry.layers
        sizes[batch]=sizes.get(batch,0)+1
        geometry.layers=1<<(batch+1)
    camera.cull_mask=0
    office.show()
    for i in labels.size():
        if not sizes.has(i):continue
        report(76.+i*2.5,"First render  %d / %d  ·  %s"%[i+1,labels.size(),labels[i]])
        # Let the browser paint the label before submitting a potentially
        # expensive shader compilation. Render just this group once.
        await get_tree().process_frame
        camera.cull_mask=1<<(i+1)
        if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
    report(99.,"Drawing the complete office")
    await get_tree().process_frame
    for geometry in originals:
        geometry.layers=originals[geometry]
    camera.cull_mask=saved_mask
    if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
