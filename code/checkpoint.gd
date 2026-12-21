extends RefCounted
## File-only operations. The writer receives a serialized snapshot and two
## value lists, never a scene object or the player's live progress dictionary.
const Ink=preload("res://code/chronicle.gd")

static func _valid_number(value):
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value)

static func read(path:String,maps:Array,quests:Array):
	if not FileAccess.file_exists(path):return {}
	var reader=JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path))!=OK:return {}
	var record=reader.data
	if not record is Dictionary:return {}
	if not record.get("map") is String or not record.map in maps:return {}
	if not record.get("progress") is Dictionary:return {}
	# A cosmetic choice must not invalidate a playable chapter.
	if not record.progress.get("sword") is String:record.progress.sword=Ink.FRESH.sword
	# Older saves can omit flags. A damaged reward flag must not silently
	# become false while the rest of the quest is marked complete.
	for key in Ink.FRESH:
		if record.progress.has(key) and typeof(record.progress[key])!=typeof(Ink.FRESH[key]):return {}
	if not record.progress.get("quest","") in quests:return {}
	if not record.progress.get("rank","") in ["","S","A","B"]:return {}
	if not record.progress.get("cliff_rank","") in ["","S","A","B"]:return {}
	if not _valid_number(record.get("x")) or not _valid_number(record.get("z")):return {}
	if not _valid_number(record.get("day",0)) or not _valid_number(record.get("hp",100.)):return {}
	if not record.get("mute",false) is bool or not record.get("rain",false) is bool:return {}
	return record

static func write(path:String,content:String,maps:Array,quests:Array)->bool:
	var tmp=path+".part"
	var writer=FileAccess.open(tmp,FileAccess.WRITE)
	if writer==null:return false
	writer.store_string(content)
	writer.close()
	# Rotate only complete records. If the main file was damaged, keep
	# the last good copy until the replacement has been read back.
	if read(tmp,maps,quests).is_empty():return false
	if not read(path,maps,quests).is_empty():
		if DirAccess.rename_absolute(path,path+".last")!=OK:return false
	return DirAccess.rename_absolute(tmp,path)==OK
