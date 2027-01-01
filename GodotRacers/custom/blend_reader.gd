extends RefCounted
## Local static-mesh reader for browsers and machines without Blender.
## Reads saved DNA field offsets. No Blender scripts, drivers or links run.
const MAX_BYTES := 192 * 1024 * 1024
const MAX_TRIANGLES := 500000
var data: PackedByteArray
var blocks := {}
var sizes := {}
var fields := {}
var objects: Array[int] = []
var file_global := 0
var error := ""
var cursor := 0
var dna_end := 0
var budget := MAX_TRIANGLES
var transforms := {}
var meshes := {}

func _fail(reason: String) -> bool:
	if error.is_empty(): error = reason
	return false

# Blender's compressed saves concatenate independent Zstandard frames and
# finish with a skippable seek table. Never trust a frame's declared size.
func _unpack(src: PackedByteArray) -> bool:
	if src.size() < 24 or src.size() > MAX_BYTES: return false
	if src.decode_u32(0) != 0xfd2fb528:
		data = src
		return true
	var i := 0
	while i + 8 <= src.size():
		var magic := src.decode_u32(i)
		if (magic & 0xfffffff0) == 0x184d2a50:
			i += 8 + src.decode_u32(i+4)
			continue
		if magic != 0xfd2fb528: return false
		var start := i
		var flags := src[i+4]
		var single := (flags & 32) != 0
		i += 5 + int(not single) + int([0,1,2,4][flags & 3])
		var width: int = [int(single),2,4,8][flags >> 6]
		if width == 0 or i+width > src.size(): return false
		var count := 256 if width == 2 else 0
		for k in width: count += src[i+k] << (8*k)
		if count < 0 or count > MAX_BYTES-data.size(): return false
		i += width
		while true:
			if i+3 > src.size(): return false
			var h := src.decode_u16(i) | (src[i+2] << 16)
			i += 3 + (1 if ((h>>1)&3)==1 else h>>3)
			if h & 1: break
		if flags & 4: i += 4
		if i > src.size(): return false
		if count:
			var frame := src.slice(start,i).decompress(count,FileAccess.COMPRESSION_ZSTD)
			if frame.size() != count: return false
			data.append_array(frame)
	return i == src.size()

func _str(at: int, limit: int) -> String:
	if at <= 0 or at >= data.size(): return ""
	var end := at
	while end < mini(at+limit,data.size()) and data[end]: end += 1
	return data.slice(at,end).get_string_from_utf8()

func _names(tag: String) -> PackedStringArray:
	var result := PackedStringArray()
	if cursor+8 > dna_end or _str(cursor,4) != tag: return result
	var count := data.decode_u32(cursor+4)
	if count > 65536: return result
	cursor += 8
	for i in count:
		var s := _str(cursor,512)
		cursor += s.to_utf8_buffer().size()+1
		if cursor > dna_end: return []
		result.append(s)
	return result

func _dna(start: int) -> bool:
	cursor = start+4
	var names := _names("NAME")
	cursor = start+((cursor-start+3)&~3)
	var types := _names("TYPE")
	cursor = start+((cursor-start+3)&~3)
	if names.is_empty() or types.is_empty() or _str(cursor,4)!="TLEN": return false
	cursor += 4
	if cursor+2*types.size()>dna_end: return false
	for t in types:
		sizes[t] = data.decode_u16(cursor)
		cursor += 2
	cursor = start+((cursor-start+3)&~3)
	if cursor+8>dna_end or _str(cursor,4)!="STRC": return false
	var count := data.decode_u32(cursor+4)
	if count > types.size(): return false
	cursor += 8
	for i in count:
		if cursor+4>dna_end: return false
		var index := data.decode_u16(cursor)
		var total := data.decode_u16(cursor+2)
		cursor += 4
		if index>=types.size() or cursor+total*4>dna_end: return false
		var row := {}
		var offset := 0
		for j in total:
			var t := data.decode_u16(cursor)
			var n := data.decode_u16(cursor+2)
			cursor += 4
			if t>=types.size() or n>=names.size(): return false
			var field := names[n]
			var width: int = 8 if "*" in field else sizes[types[t]]
			var parts := field.split("[")
			for k in range(1,parts.size()):
				var length := parts[k].to_int()
				if length < 0 or length > 65535: return false
				width *= length
				if width > 65535: return false
			row[parts[0].replace("*","")] = offset
			offset += width
		fields[types[index]] = row
	return true

func _index() -> bool:
	var modern := _str(7,6) == "17-01v"
	if data.slice(0,7).get_string_from_ascii()!="BLENDER" or (not modern and _str(7,2)!="-v"): return false
	var pos := 17 if modern else 12
	var header := 32 if modern else 24
	var dna := 0
	while pos+header <= data.size():
		var code := _str(pos,4)
		var size := data.decode_s64(pos+16) if modern else data.decode_u32(pos+4)
		var addr := data.decode_s64(pos+8)
		pos += header
		if size < 0 or size > data.size()-pos or blocks.size()>300000: return false
		if code=="DNA1":
			dna = pos
			dna_end = pos+size
		elif code=="GLOB": file_global = pos
		elif code=="OB": objects.append(pos)
		if addr: blocks[addr] = pos
		pos += size
	return dna > 0 and _dna(dna) and objects.size() <= 12000

# Traverse only the active scene. Orphan datablocks, alternative scenes and
# hidden collections should not introduce invisible walls or extra pickups.
func _visible_objects() -> Dictionary:
	var scene := _ptr(_at(file_global,"FileGlobal","curscene"))
	var queue := [_ptr(_at(scene,"Scene","master_collection"))]
	var used := {}
	var active := {}
	while not queue.is_empty():
		var group: int = queue.pop_back()
		if not group or used.has(group): continue
		used[group] = true
		if data[_at(group,"Collection","flag")] & 1: continue
		for chain in ["gobject","children"]:
			var link := _ptr(_at(group,"Collection",chain))
			while link and not used.has(link):
				used[link] = true
				if chain=="children":
					queue.append(_ptr(_at(link,"CollectionChild","collection")))
				else:
					active[_ptr(_at(link,"CollectionObject","ob"))] = true
				link = _ptr(link)
	return active

func _at(base: int, kind: String, key: String) -> int:
	if not base or not fields.has(kind) or not fields[kind].has(key): return 0
	var at: int = base + fields[kind][key]
	return at if at+8 <= data.size() else 0

func _ptr(at: int) -> int:
	return blocks.get(data.decode_s64(at),0) if at>0 and at+8<=data.size() else 0

func _int(at: int) -> int:
	return data.decode_s32(at) if at else 0

func _vec(at: int) -> Vector3:
	if at<=0 or at+12>data.size(): return Vector3.ZERO
	return Vector3(data.decode_float(at),data.decode_float(at+4),data.decode_float(at+8))

func _transform(obj: int, depth := 0) -> Transform3D:
	if transforms.has(obj): return transforms[obj]
	if depth>48:
		_fail("Check the parent hierarchy in Blender.")
		return Transform3D.IDENTITY
	var mode := data.decode_s16(_at(obj,"Object","rotmode"))
	var axes := Basis.IDENTITY
	if mode == 0:
		var q := _at(obj,"Object","quat")
		var v := _vec(q+4)
		var quat := Quaternion(v.x,v.y,v.z,data.decode_float(q))
		if quat.length_squared()>0.00001: axes = Basis(quat.normalized())
	elif mode == -1:
		var axis := _vec(_at(obj,"Object","rotAxis")).normalized()
		if not axis.is_zero_approx(): axes = Basis(axis,data.decode_float(_at(obj,"Object","rotAngle")))
	elif mode in [1,2,3,4,5,6]:
		var angles := _vec(_at(obj,"Object","rot"))+_vec(_at(obj,"Object","drot"))
		# Blender lists extrinsic axes, Godot takes the reverse order.
		axes = Basis.from_euler(angles,[0,5,3,4,1,2,0][mode])
	var scale := _vec(_at(obj,"Object","size"))*_vec(_at(obj,"Object","dscale"))
	var local := Transform3D(axes.scaled_local(scale), _vec(_at(obj,"Object","loc"))+_vec(_at(obj,"Object","dloc")))
	var parent := _ptr(_at(obj,"Object","parent"))
	if parent:
		var p := _at(obj,"Object","parentinv")
		var inv := Transform3D(_vec(p),_vec(p+16),_vec(p+32),_vec(p+48))
		local = _transform(parent,depth+1)*inv*local
	transforms[obj] = local
	return local

func _attribute(mesh: int, domain: String, key: String) -> int:
	var storage := _at(mesh,"Mesh","attribute_storage")
	var layer := "Attribute" if storage else "CustomDataLayer"
	var base := storage if storage else _at(mesh,"Mesh",domain)
	var attrs := _ptr(_at(base,"AttributeStorage","dna_attributes") if storage else _at(base,"CustomData","layers"))
	var count := _int(_at(base,"AttributeStorage","dna_attributes_num") if storage else _at(base,"CustomData","totlayer"))
	var stride: int = sizes.get(layer,0)
	if not attrs or stride<1 or count>4096 or attrs+stride*count>data.size(): return 0
	for i in count:
		var row := attrs+i*stride
		var at := _at(row,layer,"name")
		if _str(_ptr(at) if storage else at,68)!=key: continue
		var value := _ptr(_at(row,layer,"data"))
		return _ptr(_at(value,"AttributeArray","data")) if storage else value
	return 0

func _material(mesh: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var first := _ptr(_ptr(_at(mesh,"Mesh","mat")))
	var rgb := _vec(_at(first,"Material","r"))
	if first and rgb.is_finite(): mat.albedo_color = Color(rgb.x,rgb.y,rgb.z).linear_to_srgb()
	else: mat.albedo_color = Color("99a6b8")
	return mat

func _geometry(mesh: int) -> ArrayMesh:
	if meshes.has(mesh): return meshes[mesh]
	var n := _int(_at(mesh,"Mesh","totvert"))
	var f := _int(_at(mesh,"Mesh","totpoly"))
	var c := _int(_at(mesh,"Mesh","totloop"))
	if f<=0: return null
	var v := _attribute(mesh,"vdata","position")
	var l := _attribute(mesh,"ldata",".corner_vert")
	var offsets := _ptr(_at(mesh,"Mesh","poly_offset_indices"))
	if not v or not l or not offsets or n<=0 or n>1000000 or c<f*3 or c-2*f>budget or v+12*n>data.size() or offsets+4*(f+1)>data.size() or l+4*c>data.size():
		_fail("Unsupported mesh. Apply modifiers and save a Blender 4.x or 5.x file, or export GLB.")
		return null
	var verts := data.slice(v,v+n*12).to_vector3_array()
	var loops := data.slice(l,l+c*4).to_int32_array()
	var starts := data.slice(offsets,offsets+4*(f+1)).to_int32_array()
	if starts[0]!=0 or starts[f]!=c: return null
	for vertex in verts:
		if not vertex.is_finite(): return null
	for index in loops:
		if index<0 or index>=n: return null
	var surface := SurfaceTool.new()
	var triangle_count := 0
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in f:
		var a := starts[face]
		var b := starts[face+1]
		if b-a<3 or b>c or b-a>4096: return null
		var poly := PackedVector3Array()
		for j in range(a,b): poly.append(verts[loops[j]])
		var order := PackedInt32Array([0,1,2])
		if poly.size()>3:
			var normal := Vector3.ZERO
			for i in poly.size(): normal += poly[i-1].cross(poly[i])
			if normal.is_zero_approx(): continue
			var basis := Basis(Quaternion(normal.normalized(),Vector3.BACK))
			var flat := PackedVector2Array()
			for point in poly:
				var p := basis*point
				flat.append(Vector2(p.x,p.y))
			order = Geometry2D.triangulate_polygon(flat)
		triangle_count += order.size()/3
		for j in range(0,order.size(),3):
			# Godot uses clockwise front faces.
			surface.add_vertex(poly[order[j]])
			surface.add_vertex(poly[order[j+2]])
			surface.add_vertex(poly[order[j+1]])
	if not triangle_count: return null
	surface.generate_normals()
	surface.set_material(_material(mesh))
	var result := surface.commit()
	meshes[mesh] = result
	return result

func read(src: PackedByteArray) -> Node3D:
	if not _unpack(src) or not _index():
		_fail("Unable to read this .blend file. Try a Blender 4.x or 5.x save, or export GLB.")
		return null
	var root := Node3D.new()
	var frame := Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3.ZERO)
	var visible := _visible_objects()
	for obj in objects:
		if not visible.has(obj): continue
		var kind := data.decode_s16(_at(obj,"Object","type"))
		if kind not in [0,1] or data.decode_u16(_at(obj,"Object","restrictflag")) & 1: continue
		var name := _str(_at(_at(obj,"Object","id"),"ID","name")+2,256)
		var node: Node3D
		if kind==0:
			if not name.begins_with("Item_"): continue
			node = Node3D.new()
		else:
			if _ptr(_at(obj,"Object","modifiers")):
				_fail("Apply modifiers in Blender first, or export your track as GLB.")
				break
			var geometry := _geometry(_ptr(_at(obj,"Object","data")))
			if not error.is_empty(): break
			if not geometry: continue
			budget -= geometry.surface_get_array_len(0)/3
			if budget<0:
				_fail("Please reduce your track to 500,000 triangles or fewer.")
				break
			node = MeshInstance3D.new()
			node.mesh = geometry
		node.name = name
		node.transform = frame*_transform(obj)
		root.add_child(node)
		if not error.is_empty(): break
	if not error.is_empty():
		root.free()
		return null
	return root
