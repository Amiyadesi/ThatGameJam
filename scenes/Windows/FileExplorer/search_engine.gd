class_name SearchEngine
extends RefCounted

class SearchResult:
	var item_path: String
	var item_type: String  # "file", "folder"
	var item_resource: Resource
	var parent_path: String
	
	func _init(path: String, type: String, resource: Resource, parent: String = ""):
		item_path = path
		item_type = type
		item_resource = resource
		parent_path = parent

static func search_recursive(query: String, root_folder: FolderResource, current_path: String = "") -> Array[SearchResult]:
	"""递归搜索文件夹中的文件和子文件夹"""
	var results: Array[SearchResult] = []
	
	if query.strip_edges() == "":
		return results
	
	var query_lower = query.to_lower()
	
	# 搜索当前文件夹的文件
	for file in root_folder.files:
		if _matches_query(file.file_name, query_lower):
			var file_path = current_path + "/" + file.file_name if current_path != "" else file.file_name
			results.append(SearchResult.new(file_path, "file", file, current_path))
	
	# 搜索子文件夹
	for subfolder in root_folder.sub_folders:
		var subfolder_path = current_path + "/" + subfolder.folder_name if current_path != "" else subfolder.folder_name
		
		# 检查文件夹名称是否匹配
		if _matches_query(subfolder.folder_name, query_lower):
			results.append(SearchResult.new(subfolder_path, "folder", subfolder, current_path))
		
		# 递归搜索子文件夹内容
		var sub_results = search_recursive(query, subfolder, subfolder_path)
		results.append_array(sub_results)
	
	return results

static func search_by_type(query: String, root_folder: FolderResource, file_type: String, current_path: String = "") -> Array[SearchResult]:
	"""按文件类型搜索"""
	var results: Array[SearchResult] = []
	
	if query.strip_edges() == "" or file_type.strip_edges() == "":
		return results
	
	var query_lower = query.to_lower()
	var type_lower = file_type.to_lower()
	
	# 搜索当前文件夹的文件
	for file in root_folder.files:
		if _matches_query(file.file_name, query_lower) and file.file_type.to_lower() == type_lower:
			var file_path = current_path + "/" + file.file_name if current_path != "" else file.file_name
			results.append(SearchResult.new(file_path, "file", file, current_path))
	
	# 递归搜索子文件夹
	for subfolder in root_folder.sub_folders:
		var subfolder_path = current_path + "/" + subfolder.folder_name if current_path != "" else subfolder.folder_name
		var sub_results = search_by_type(query, subfolder, file_type, subfolder_path)
		results.append_array(sub_results)
	
	return results

static func _matches_query(text: String, query: String) -> bool:
	"""检查文本是否匹配查询（支持模糊匹配）"""
	var text_lower = text.to_lower()
	
	# 精确匹配
	if text_lower == query:
		return true
	
	# 包含匹配
	if text_lower.contains(query):
		return true
	
	# 模糊匹配（简单实现：检查所有字符是否按顺序出现）
	# 例如 query=abc，text_lower=AxByCz -> true
	var i := 0
	var j := 0
	while i < text_lower.length() and j < query.length():
		if text_lower[i] == query[j]:
			j += 1
		i += 1
	return j == query.length()

static func sort_results(results: Array[SearchResult], sort_by: String = "name") -> Array[SearchResult]:
	"""排序搜索结果"""
	var sorted_results = results.duplicate()
	
	match sort_by:
		"name":
			sorted_results.sort_custom(func(a, b): return a.item_path.to_lower() < b.item_path.to_lower())
		"type":
			sorted_results.sort_custom(func(a, b): return a.item_type < b.item_type)
		"path":
			sorted_results.sort_custom(func(a, b): return a.item_path < b.item_path)
	
	return sorted_results

static func get_file_icon_path(item_type: String, file_type: String = "") -> String:
	"""获取文件图标路径"""
	match item_type:
		"folder":
			return "res://assets/icon/FileExplorer.png"
		"file":
			match file_type.to_lower():
				"txt":
					return "res://assets/icon/webicon.png"  # 使用临时图标
				"mp3":
					return "res://assets/icon/Music.png"
				"png", "jpg", "jpeg":
					return "res://assets/icon/Antivirus.png"  # 使用临时图标
				"software":
					return "res://assets/icon/webicon.png"
				_:
					return "res://icon.svg"  # 默认图标
		_:
			return "res://icon.svg"
