extends CanvasLayer

const OFFICE := "Loading Office"
const WORKERS := "Loading Office Workers"
const DESKS := "Loading Desks"
const PLANTS := "Loading Plants"
const DETAILS := "Loading Details"
# Share a frame between cheap steps while keeping long imports separated.
const SETUP_BUDGET_US := 8000
var slice_started := 0
const ASSETS:=[
    "Office.glb","DeskKit.glb","Workstation.glb","Arm-Low.glb","Headset.glb",
    "coworker.glb","cast/Boss.glb","cast/June.glb","cast/Kit.glb","cast/Leon.glb",
    "cast/Elle.glb","cast/Mara.glb","cast/Milo.glb","cast/Nina.glb","cast/Otto.glb","cast/Ravi.glb","main.tscn"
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
    progress.step=.01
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
        status.text=caption

func checkpoint(percent:float,caption:String,force:=false):
    if not force and Time.get_ticks_usec()-slice_started < SETUP_BUDGET_US:
        return
    report(percent,caption)
    await get_tree().process_frame
    slice_started=Time.get_ticks_usec()

func step(percent:float,_detail:String):
    var caption:=OFFICE
    if percent==63.:
        caption=PLANTS
    elif percent>=61. and percent<72.:
        caption=DESKS
    elif percent>=89. and percent<97.:
        caption=WORKERS
    elif (percent>=72. and percent<76.) or percent>=83.:
        caption=DETAILS
    await checkpoint(remap(percent,58.,97.,58.,84.),caption,percent==63.)

func begin():
    if loading:return
    loading=true
    if not web_shell:
        button.hide()
        gear.show()
        progress.show()
    # Hold the resources until the scene references them. The first yield
    # lets the loading overlay paint before the first synchronous import.
    var assets:Array[Resource]=[]
    for i in ASSETS.size():
        await checkpoint(40.+18.*i/ASSETS.size(),WORKERS if i>=5 and i<ASSETS.size()-1 else OFFICE,i==0)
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
    await warm_view(office,ceiling)
    report(100,"Ready")
    office.process_mode=Node.PROCESS_MODE_INHERIT
    get_tree().current_scene=office
    if web_shell:JavaScriptBridge.eval("window.officeReady()")
    queue_free()

# Draw the room, desks and remaining actors/effects in three passes. Keep
# gameplay disabled until the complete scene has actually reached the screen.
func warm_view(office:Node3D,ceiling:Node3D):
    var desks:=ceiling.get_node("Workstations") as Node3D
    var quest:=office.get_node("Quest") as Node3D
    var desks_visible:=desks.visible
    var quest_visible:=quest.visible
    desks.hide()
    quest.hide()
    office.show()
    await draw_stage(85.,OFFICE)
    desks.visible=desks_visible
    await draw_stage(90.,DESKS)
    quest.visible=quest_visible
    await draw_stage(96.,WORKERS)

func draw_stage(percent:float,caption:String):
    report(percent,caption)
    if DisplayServer.get_name()=="headless":
        await get_tree().process_frame
    else:
        await RenderingServer.frame_post_draw
