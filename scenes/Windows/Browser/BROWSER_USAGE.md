# 浏览器导航系统使用说明

## 功能概述

浏览器窗口实现了完整的网页导航系统，支持：

1. **自动加载网页** - 从容器中读取所有网页节点
2. **主页导航** - 启动时显示主页，点击返回按钮回到主页
3. **按钮导航** - 点击文章按钮跳转到对应网页
4. **URL 导航** - 通过地址栏输入 URL 跳转
5. **错误处理** - 访问不存在的网页时显示 404 错误页面
6. **地址栏同步** - 跳转时自动更新地址栏显示

## 网页结构

### 当前可用网页

浏览器会自动从 `BrowserContainer` 中加载以下网页：

| 网页名称 | URL | 说明 |
|---------|-----|------|
| Home | https://www.home.com | 主页，显示文章列表 |
| Article | https://www.article1.com | 文章1页面 |
| Article2 | https://www.article2.com | 文章2页面 |
| Article3 | https://www.article3.com | 文章3页面 |
| Article4 | https://www.article4.com | 文章4页面 |
| Decrypt | https://www.decrypt.com | 解密工具页面 |
| Error | https://www.error.com | 404错误页面 |

### 添加新网页

要添加新网页：

1. 在场景编辑器中，在 `BrowserContainer` 下添加新的 `Control` 节点
2. 设置节点名称（例如 "NewPage"）
3. 在 `_get_url_for_page()` 方法中添加对应的 URL 映射：

```gdscript
func _get_url_for_page(page_name: String) -> String:
	match page_name:
		# ... 现有映射 ...
		"NewPage":
			return "https://www.newpage.com"
		_:
			return "https://www.unknown.com"
```

4. 如果需要从主页访问，在主页上添加按钮并连接信号：

```gdscript
@onready var new_page_button: Button = %NewPageButton

func _connect_signals() -> void:
	# ... 现有连接 ...
	if new_page_button:
		new_page_button.pressed.connect(func(): navigate_to_page("NewPage"))
```

## 导航方式

### 1. 返回主页

点击 **⬅ (Prev)** 按钮返回主页。

```gdscript
# 代码中调用
navigate_to_home()
```

### 2. 刷新页面

点击 **🗘 (Reload)** 按钮刷新当前页面。

```gdscript
# 代码中调用
_on_reload_pressed()
```

### 3. 点击按钮导航

在主页上点击文章按钮跳转到对应文章页面。

```gdscript
# 代码中调用
navigate_to_page("Article")  # 跳转到文章1
navigate_to_page("Article2") # 跳转到文章2
```

### 4. 地址栏导航

在地址栏输入 URL 并按 Enter 键跳转。

**支持的格式**：
- 完整 URL: `https://www.article1.com`
- 简化格式: `www.article1.com` (自动补全为 `https://www.article1.com`)

**示例**：
```
输入: https://www.decrypt.com
结果: 跳转到解密工具页面

输入: www.article2.com
结果: 自动补全为 https://www.article2.com，跳转到文章2

输入: https://www.notexist.com
结果: 显示 404 错误页面
```

### 5. 收藏栏快捷方式

点击收藏栏中的图标快速访问常用网页（如解密工具）。

## 核心 API

### 公共方法

#### `navigate_to_home()`
导航到主页。

```gdscript
navigate_to_home()
```

#### `navigate_to_page(page_name: String)`
通过页面名称导航。

```gdscript
navigate_to_page("Article")   # 跳转到文章1
navigate_to_page("Decrypt")   # 跳转到解密工具
navigate_to_page("NotExist")  # 显示错误页面
```

#### `navigate_to_url(url: String)`
通过 URL 导航。

```gdscript
navigate_to_url("https://www.article1.com")  # 跳转到文章1
navigate_to_url("https://www.unknown.com")   # 显示错误页面
```

### 内部方法

#### `_initialize_pages()`
初始化网页列表，从容器中读取所有网页节点。

#### `_get_url_for_page(page_name: String) -> String`
根据页面名称返回对应的 URL。

#### `_show_page(page: WebPage)`
显示指定页面，隐藏其他页面，更新地址栏。

#### `_show_error_page()`
显示 404 错误页面。

## 数据结构

### WebPage 类

```gdscript
class WebPage:
	var name: String    # 网页名称（节点名称）
	var url: String     # 网页 URL
	var node: Control   # 网页节点引用
```

### 变量

```gdscript
var pages: Array[WebPage] = []  # 所有可用网页
var current_page: WebPage       # 当前显示的网页
var home_page: WebPage          # 主页引用
```

## 工作流程

### 初始化流程

1. `_ready()` 被调用
2. `_initialize_pages()` 扫描 `BrowserContainer` 的子节点
3. 为每个网页创建 `WebPage` 对象
4. 设置主页引用
5. 隐藏所有页面
6. `_connect_signals()` 连接所有按钮信号
7. `navigate_to_home()` 显示主页

### 导航流程

#### 通过按钮导航
```
用户点击按钮
  ↓
按钮信号触发
  ↓
调用 navigate_to_page(page_name)
  ↓
查找匹配的页面
  ↓
找到 → _show_page(page)
未找到 → _show_error_page()
  ↓
更新显示和地址栏
```

#### 通过地址栏导航
```
用户输入 URL 并按 Enter
  ↓
_on_search_submitted(url) 被调用
  ↓
URL 格式化（补全 https://）
  ↓
调用 navigate_to_url(url)
  ↓
查找匹配的 URL
  ↓
找到 → _show_page(page)
未找到 → _show_error_page()
  ↓
更新显示和地址栏
```

## 错误处理

### 404 错误页面

当访问不存在的网页时，自动显示错误页面：

- 显示红色 ⨷ 图标
- 显示 "Error:404" 文本
- 显示 "网页不存在" 提示

**触发条件**：
1. 通过 `navigate_to_page()` 访问不存在的页面名称
2. 通过 `navigate_to_url()` 访问不存在的 URL
3. 在地址栏输入不存在的 URL

## 调试信息

浏览器会在控制台输出调试信息：

```
浏览器初始化完成，共加载 7 个网页
  - Home: https://www.home.com
  - Article: https://www.article1.com
  - Article2: https://www.article2.com
  - Article3: https://www.article3.com
  - Article4: https://www.article4.com
  - Decrypt: https://www.decrypt.com
  - Error: https://www.error.com

导航到: Home (https://www.home.com)
导航到: Decrypt (https://www.decrypt.com)
```

## 扩展建议

### 1. 历史记录

添加浏览历史功能：

```gdscript
var history: Array[WebPage] = []
var history_index: int = -1

func navigate_with_history(page: WebPage):
	# 清除前进历史
	if history_index < history.size() - 1:
		history.resize(history_index + 1)
	
	history.append(page)
	history_index = history.size() - 1
	_show_page(page)

func go_back():
	if history_index > 0:
		history_index -= 1
		_show_page(history[history_index])

func go_forward():
	if history_index < history.size() - 1:
		history_index += 1
		_show_page(history[history_index])
```

### 2. 书签系统

添加书签管理：

```gdscript
var bookmarks: Array[WebPage] = []

func add_bookmark(page: WebPage):
	if not bookmarks.has(page):
		bookmarks.append(page)

func remove_bookmark(page: WebPage):
	bookmarks.erase(page)
```

### 3. 标签页

支持多标签浏览：

```gdscript
class Tab:
	var page: WebPage
	var title: String

var tabs: Array[Tab] = []
var active_tab_index: int = 0
```

### 4. 搜索引擎

添加搜索功能：

```gdscript
func search(query: String):
	# 如果不是 URL，使用搜索引擎
	if not query.contains("."):
		var search_url = "https://www.search.com?q=" + query
		# 显示搜索结果页面
```

## 性能考虑

- 所有网页节点在初始化时加载，只切换可见性
- 不会重复创建或销毁节点
- 适合中等数量的网页（< 20 个）
- 如果网页数量很多，考虑按需加载

## 游戏集成

浏览器系统可以用于：

1. **任务系统** - 玩家需要访问特定网页完成任务
2. **解谜游戏** - 在不同网页间寻找线索
3. **信息收集** - 从网页中获取游戏信息
4. **工具访问** - 提供游戏内工具（如解密工具）

## 测试清单

- [ ] 启动时显示主页
- [ ] 点击 Prev 按钮返回主页
- [ ] 点击 Reload 按钮刷新当前页面
- [ ] 点击文章按钮跳转到对应页面
- [ ] 点击解密按钮跳转到解密工具
- [ ] 在地址栏输入完整 URL 跳转
- [ ] 在地址栏输入简化 URL 自动补全
- [ ] 输入不存在的 URL 显示错误页面
- [ ] 跳转时地址栏自动更新
- [ ] 所有网页都能正常显示
