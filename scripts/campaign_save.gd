extends RefCounted
# Transactional, backwards-compatible ConfigFile storage. Pending files are
# deliberately NOT recovery candidates: a failed module payment must not
# become committed on the next launch.
const BACKUP: String = ".bak"
const PENDING: String = ".pending"
const CORRUPT: String = ".corrupt"
const LEVEL_COUNT: int = 30

static func nonnegative_int(value: Variant) -> bool:
	return typeof(value)==TYPE_INT and int(value)>=0

static func valid_time(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)>=0.0

static func valid(config: ConfigFile) -> bool:
	if config==null or not config.has_section_key("progress","records"):
		return false
	var records: Variant = config.get_value("progress","records",{})
	if not records is Dictionary:
		return false
	for key in records:
		if typeof(key)!=TYPE_STRING:
			return false
		var name: String = str(key)
		if not name.is_valid_int() or str(int(name))!=name or int(name)<0 or int(name)>=LEVEL_COUNT:
			return false
		var record: Variant = records[key]
		if not record is Dictionary:
			return false
		if not nonnegative_int(record.get("gems",-1)) or int(record["gems"])>3:
			return false
		if not nonnegative_int(record.get("coins",-1)) or not valid_time(record.get("time",-1)):
			return false
		if record.has("medals") and (not nonnegative_int(record["medals"]) or int(record["medals"])>3):
			return false
		if record.has("treasure") and typeof(record["treasure"])!=TYPE_BOOL:
			return false
	if not nonnegative_int(config.get_value("workshop","spent",0)):
		return false
	if typeof(config.get_value("workshop","selected","none"))!=TYPE_STRING:
		return false
	if typeof(config.get_value("input","touch_mode",0))!=TYPE_INT:
		return false
	for key in ["sound","shake"]:
		if typeof(config.get_value("feedback",key,true))!=TYPE_BOOL:
			return false
	return true

static func read_valid(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var config := ConfigFile.new()
	if config.load(path)!=OK or not valid(config):
		return null
	return config

static func load_best(path: String) -> Dictionary:
	var primary: ConfigFile = read_valid(path)
	if primary!=null:
		return {"config":primary,"source":"primary"}
	var backup: ConfigFile = read_valid(path+BACKUP)
	if backup!=null:
		return {"config":backup,"source":"backup"}
	var exists: bool = FileAccess.file_exists(path) or FileAccess.file_exists(path+BACKUP)
	return {"config":null,"source":"invalid" if exists else "missing"}

static func absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)

static func remove_if_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute(path))

static func equal_config(a: ConfigFile, b: ConfigFile) -> bool:
	if a==null or b==null or a.get_sections().size()!=b.get_sections().size():
		return false
	for section in a.get_sections():
		if not b.has_section(section) or a.get_section_keys(section).size()!=b.get_section_keys(section).size():
			return false
		for key in a.get_section_keys(section):
			if not b.has_section_key(section,key) or a.get_value(section,key)!=b.get_value(section,key):
				return false
	return true

static func verified_pending(path: String, expected: PackedByteArray) -> bool:
	# ConfigFile's text serializer can round floating-point times. Verify
	# the actual serialized UTF-8 bytes, then independently validate the
	# parsed campaign schema, rather than comparing the original floats.
	if expected.is_empty() or FileAccess.get_file_as_bytes(path)!=expected:
		return false
	return read_valid(path)!=null

static func save_config(path: String, config: ConfigFile) -> Error:
	if not valid(config):
		return ERR_INVALID_DATA
	var pending: String = path+PENDING
	# Do not rename over a directory (including a filesystem conflict).
	for file_path in [path,pending,path+BACKUP,path+CORRUPT]:
		if DirAccess.dir_exists_absolute(absolute(file_path)):
			return ERR_CANT_CREATE
	var expected: PackedByteArray = config.encode_to_text().to_utf8_buffer()
	var file: FileAccess = FileAccess.open(pending,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_buffer(expected)
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result!=OK:
		remove_if_file(pending)
		return result
	if not verified_pending(pending,expected):
		remove_if_file(pending)
		return ERR_INVALID_DATA
	if FileAccess.file_exists(path):
		# Never rotate corrupt bytes over a known-good backup.
		var destination: String = path+BACKUP if read_valid(path)!=null else path+CORRUPT
		result = DirAccess.rename_absolute(absolute(path),absolute(destination))
		if result!=OK:
			remove_if_file(pending)
			return result
	# Commit point. If interrupted before this rename, the old primary or
	# backup remains the committed state. Do not promote a pending file.
	result = DirAccess.rename_absolute(absolute(pending),absolute(path))
	if result!=OK:
		remove_if_file(pending)
	return result

# Only test runners call this, with their own unique temporary save paths.
static func cleanup_test_files(path: String) -> void:
	for suffix in ["",BACKUP,PENDING,CORRUPT]:
		remove_if_file(path+suffix)
