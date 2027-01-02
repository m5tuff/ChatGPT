extends RefCounted

# Transform the existing scenery before rotor frames and culling bounds are cached.
static func dress(track: Node3D):
	for part in track.find_children("*","MeshInstance3D",true,false):
		match part.name:
			"Windmill 0","Windmill sails 0":
				part.position += Vector3(-4,0,-1)
			"Canopy_1_-2":
				part.position.x -= 5.5
			"Pinecrest overlook","Mill cherry sprays":
				part.position += Vector3(-3.4,-2.4,0)
			"Mill viaduct":
				part.position += Vector3(-2,1.8,13)
			"Pier","Pier enamel","Pier bulbs":
				# Stretch vertically from the deck, preserving the wheel island.
				part.transform = Transform3D(Basis.from_scale(Vector3(1,1.125,1)),Vector3(0,-.17,0))*part.transform
	var additions = load("res://bay.glb").instantiate()
	var materials := {}
	for mesh in additions.get_children():
		var id := str(mesh.name)
		if id in ["MillPines","PinecrestOutcrops"]:
			continue  # Uses the corresponding island material assigned by main.gd.
		var finish := 0
		if id.ends_with("Stone") or id.ends_with("Cape") or id in ["CapriRidge","ChannelIsle","OuterSound","GridReef"]:
			finish = 1
		elif id in ["BayGlazing","CampusCrown","MarinaCrown"]:
			finish = 2
		elif id.ends_with("Wood") or id in ["FacultyPlanting","GridOasis","LighthouseBluff","Glen","PierTropics"]:
			finish = 3
		elif id == "Illumination":
			finish = 5
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif id == "WheelTrim":
			finish = 4
		if not materials.has(finish):
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://bay.gdshader")
			mat.set_shader_parameter("finish",finish)
			mat.set_shader_parameter("rock",load("res://mountain_Granite.png"))
			mat.set_shader_parameter("clouds",load("res://summer.jpg"))
			materials[finish]=mat
		mesh.material_override = materials[finish]
		if id.begins_with("Distant") or id.begins_with("Maritime"):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.lod_bias = .54
	track.add_child(additions)
