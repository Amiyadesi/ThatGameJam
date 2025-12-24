extends Control

@onready var prev: Button = %Prev
@onready var relode: Button = %Relode

@onready var browser_container: VBoxContainer = $MarginContainer/BrowserContainer
@onready var browser_serach: LineEdit = %BrowserSerach

@onready var article: Button = %Article
@onready var article_2: Button = %Article2
@onready var article_3: Button = %Article3
@onready var article_4: Button = %Article4
@onready var decrypt: Button = %Decrypt

# 网页数据结构
class WebPage:
	var name: String  # 网页名称（用于内部识别）
	var url: String   # 网页地址
	var node: Control # 网页节点
	
	func _init(page_name: String, page_url: String, page_node: Control):
		name = page_name
		url = page_url
		node = page_node

# 所有可用的网页
var pages: Array[WebPage] = []

# 当前显示的网页
var current_page: WebPage = null

# 主页
var home_page: WebPage = null

func _ready() -> void:
	# 初始化网页列表
	_initialize_pages()
	
	# 连接按钮信号
	_connect_signals()
	
	# 显示主页
	navigate_to_home()

func _initialize_pages() -> void:
	"""初始化所有网页"""
	# 从 BrowserContainer 中读取所有子节点作为网页
	for child in browser_container.get_children():
		if child is Control and child != browser_container.get_node("TopColumn"):
			var page_name = child.name
			var page_url = _get_url_for_page(page_name)
			var page = WebPage.new(page_name, page_url, child)
			pages.append(page)
			
			# 设置主页
			if page_name == "Home":
				home_page = page
			
			# 初始时隐藏所有页面
			child.visible = false
	
	print("浏览器初始化完成，共加载 %d 个网页" % pages.size())
	for page in pages:
		print("  - %s: %s" % [page.name, page.url])

func _get_url_for_page(page_name: String) -> String:
	"""根据页面名称生成 URL"""
	match page_name:
		"Home":
			return "https://www.home.com"
		"Article":
			return "https://www.article1.com"
		"Article2":
			return "https://www.article2.com"
		"Article3":
			return "https://www.article3.com"
		"Article4":
			return "https://www.article4.com"
		"Decrypt":
			return "https://www.decrypt.com"
		"Error":
			return "https://www.error.com"
		_:
			return "https://www.unknown.com"

func _connect_signals() -> void:
	"""连接所有按钮信号"""
	# 导航按钮
	if prev:
		prev.pressed.connect(_on_prev_pressed)
	if relode:
		relode.pressed.connect(_on_reload_pressed)
	
	# 搜索框
	if browser_serach:
		browser_serach.text_submitted.connect(_on_search_submitted)
	
	# 主页上的文章按钮
	if article:
		article.pressed.connect(func(): navigate_to_page("Article"))
	if article_2:
		article_2.pressed.connect(func(): navigate_to_page("Article2"))
	if article_3:
		article_3.pressed.connect(func(): navigate_to_page("Article3"))
	if article_4:
		article_4.pressed.connect(func(): navigate_to_page("Article4"))
	
	# 收藏栏的解密按钮
	if decrypt:
		decrypt.pressed.connect(func(): navigate_to_page("Decrypt"))

func navigate_to_home() -> void:
	"""导航到主页"""
	if home_page:
		_show_page(home_page)

func navigate_to_page(page_name: String) -> void:
	"""导航到指定页面"""
	# 查找页面
	for page in pages:
		if page.name == page_name:
			_show_page(page)
			return
	
	# 如果页面不存在，显示错误页面
	_show_error_page()

func navigate_to_url(url: String) -> void:
	"""通过 URL 导航到页面"""
	# 查找匹配的页面
	for page in pages:
		if page.url == url:
			_show_page(page)
			return
	
	# 如果 URL 不存在，显示错误页面
	_show_error_page()

func _show_page(page: WebPage) -> void:
	"""显示指定页面"""
	# 隐藏所有页面
	for p in pages:
		p.node.visible = false
	
	# 显示目标页面
	page.node.visible = true
	current_page = page
	
	# 更新地址栏
	if browser_serach:
		browser_serach.text = page.url
	
	print("导航到: %s (%s)" % [page.name, page.url])

func _show_error_page() -> void:
	"""显示错误页面"""
	for page in pages:
		if page.name == "Error":
			_show_page(page)
			return

func _on_prev_pressed() -> void:
	"""返回主页"""
	navigate_to_home()

func _on_reload_pressed() -> void:
	"""刷新当前页面"""
	if current_page:
		_show_page(current_page)

func _on_search_submitted(new_text: String) -> void:
	"""处理搜索框提交"""
	var url = new_text.strip_edges()
	
	if url.is_empty():
		return
	
	# 如果输入的不是完整 URL，尝试补全
	if not url.begins_with("http://") and not url.begins_with("https://"):
		url = "https://" + url
	
	# 导航到 URL
	navigate_to_url(url)
