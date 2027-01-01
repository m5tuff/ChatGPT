extends Node
signal picked(path: String, data: PackedByteArray)
signal failed(message: String)
var callback: JavaScriptObject

func choose():
	if OS.has_feature("web"):
		# Open from the menu gesture. Only the chosen file is read, in memory.
		callback = JavaScriptBridge.create_callback(_received)
		var window := JavaScriptBridge.get_interface("window")
		window.kartTrackPicked = callback
		JavaScriptBridge.eval("""
			(() => {
				const picker = document.createElement('input');
				picker.type = 'file';
				picker.accept = '.blend,.glb';
				picker.hidden = true;
				document.body.appendChild(picker);
				picker.oncancel = () => picker.remove();
				picker.onchange = async () => {
					picker.remove();
					const file = picker.files[0];
					if (!file) return;
					if (file.size > 192*1024*1024) return window.kartTrackPicked('File too large. Choose a file under 192 MiB.');
					try {
						const bytes = await file.arrayBuffer();
						window.kartTrackPicked(file.name, bytes);
					} catch { window.kartTrackPicked('Unable to read the selected file.'); }
				};
				picker.click();
			})()
		""",true)
	else:
		var dialog := FileDialog.new()
		dialog.access = FileDialog.ACCESS_FILESYSTEM
		dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		dialog.use_native_dialog = true
		dialog.title = "Import Custom Track"
		dialog.filters = PackedStringArray(["*.blend,*.glb ; Blender track or GLB"])
		add_child(dialog)
		dialog.canceled.connect(dialog.queue_free)
		dialog.file_selected.connect(func(path):
			dialog.queue_free()
			picked.emit(path,PackedByteArray())
		)
		dialog.popup_centered_ratio(0.78)

func _received(args: Array):
	if args.size()!=2:
		failed.emit.call_deferred(str(args[0]))
		return
	var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(args[1])
	picked.emit.call_deferred(str(args[0]),bytes)
