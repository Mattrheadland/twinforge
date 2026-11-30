# Dev (graphics thread): what the web build pays the first time a sound plays.
# On the web (no threads) every sound plays as a browser "sample": on its first
# play Godot decodes the WHOLE file on the main thread (AudioDriverWeb::
# register_sample) and holds it as 32-bit floats. This times that same decode
# natively for each file and prints its length and the memory it takes.
#   godot --headless --path . -s res://tools/audio_cost.gd -- <dir> [<dir>...]
extends SceneTree

func _initialize() -> void:
	var tot_ms := 0.0
	for dir in OS.get_cmdline_user_args():
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() != "mp3":
				continue
			var mp3 := AudioStreamMP3.new()
			mp3.data = FileAccess.get_file_as_bytes(dir.path_join(f))
			var len := mp3.get_length()
			var n := int(AudioServer.get_mix_rate() * len)
			var t0 := Time.get_ticks_usec()
			var pb := mp3.instantiate_playback()
			pb.start()
			var out: PackedVector2Array = pb.mix_audio(1.0, n)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			tot_ms += ms
			print("AUDIO %s len=%.1fs decode_ms=%.1f MB=%.1f got=%d" % [dir.get_file() + "/" + f, len, ms, n * 16.0 / 1048576.0, out.size()])
	print("AUDIO total_ms=%.1f rate=%d" % [tot_ms, AudioServer.get_mix_rate()])
	quit()
