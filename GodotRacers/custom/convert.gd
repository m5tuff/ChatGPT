extends RefCounted
const Reader = preload("res://custom/blend_reader.gd")
const LIMIT = Reader.MAX_BYTES
var error := ""

# Blender evaluates modifiers, instances and materials. The file paths are
# process arguments, never interpolated into a shell command or Python source.
const EXPORT := """
import bpy, sys
source, dest = sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.open_mainfile(filepath=source, load_ui=False, use_scripts=False)
bpy.ops.export_scene.gltf(filepath=dest, export_format='GLB', use_visible=True,
    export_yup=True, export_apply=True, export_animations=False,
    export_cameras=False, export_lights=False, export_skins=False)
"""

func desktop(path: String, tree: SceneTree) -> Node3D:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > LIMIT:
		error = "Cannot open the file. Choose a readable local file under 192 MiB."
		return null
	if path.get_extension().to_lower()=="blend":
		var exe := OS.get_environment("BLENDER_BIN")
		if exe.is_empty(): exe = ProjectSettings.get_setting("filesystem/import/blender/blender_path","")
		if exe.is_empty() and OS.has_feature("macos"): exe = "/Applications/Blender.app/Contents/MacOS/Blender"
		var binary := "blender.exe" if OS.has_feature("windows") else "blender"
		if exe.is_empty(): exe = binary
		elif DirAccess.dir_exists_absolute(exe): exe = exe.path_join(binary)
		var dest := OS.get_user_data_dir().path_join("import-%d-%d.glb" % [OS.get_process_id(),Time.get_ticks_usec()])
		var pid := OS.create_process(exe,["--background","--factory-startup","--disable-autoexec","--python-exit-code","1","--python-expr",EXPORT,"--",path,dest])
		if pid > 0:
			var start := Time.get_ticks_msec()
			while OS.is_process_running(pid):
				if Time.get_ticks_msec()-start>120000:
					OS.kill(pid)
					error = "Blender took over two minutes. Try a smaller track or export GLB."
					return null
				await tree.create_timer(0.1).timeout
			if FileAccess.file_exists(dest):
				var converted := FileAccess.open(dest,FileAccess.READ)
				var glb := PackedByteArray()
				if converted and converted.get_length()<=LIMIT: glb=converted.get_buffer(converted.get_length())
				if converted: converted.close()
				DirAccess.remove_absolute(dest)
				if not glb.is_empty(): return decode("glb",glb)
		# Portable builds and computers without Blender use the same local
		# reader as the web game for already-applied meshes.
	return decode(path.get_extension().to_lower(),file.get_buffer(file.get_length()))

func decode(ext: String, bytes: PackedByteArray) -> Node3D:
	if ext=="blend":
		var reader := Reader.new()
		var result := reader.read(bytes)
		error = reader.error
		return result
	error = "Choose a .blend file or a self-contained .glb export."
	if ext!="glb" or bytes.size()<24 or bytes.size()>LIMIT or bytes.decode_u32(0)!=0x46546c67: return null
	var end := 20+bytes.decode_u32(12)
	if end>bytes.size(): return null
	var info = JSON.parse_string(bytes.slice(20,end).get_string_from_utf8())
	if not info is Dictionary: return null
	for key in ["buffers","images"]:
		if not info.get(key,[]) is Array: return null
		for entry in info.get(key,[]):
			if not entry is Dictionary or entry.has("uri"): return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	var scene := doc.generate_scene(state,30,false,false)
	if scene is Node3D:
		error = ""
		return scene
	if scene: scene.free()
	return null
