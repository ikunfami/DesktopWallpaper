# DesktopWallpaper

DesktopWallpaper（桌面壁纸）是一款原生 macOS 壁纸管理应用。图片会复制到 App 自己的壁纸库中，原始文件保持不变。

**当前版本：v1.0.2 · 作者：@ikunfami**

## 功能

- 一次选择多张图片，或通过“打开方式”添加到壁纸库。
- 使用图片内容的 SHA-256 去重，重复图片不会再次添加。
- 当前桌面壁纸单独显示在首页顶部，并带绿色高亮标识。
- 其余图片按实际添加到壁纸库的日期分组，最新日期在前。
- 添加时间保存在本地元数据中，不受文件修改时间和重命名影响。
- 三列等宽卡片布局，图片按卡片尺寸裁剪，长文件名自动截断。
- 右键图片后先选中对应卡片，再显示查看、设为壁纸、重命名、访达打开和删除菜单。
- 当前壁纸禁止重复设置、重命名和删除。
- 点击空白区域取消选择，未选择时隐藏底部操作栏。
- 批量选择、全选、取消全选和批量删除；批量模式隐藏当前壁纸与设置入口。
- 选中图片后，底部显示文件名和文件大小。
- 设置弹窗提供日志和访达按钮，日志点击后使用默认文档应用打开，并显示版本号和作者信息。
- 可在设置中开启网站标签页，与壁纸库分开显示；内置彼岸图网、壁纸网、极简壁纸和 wallhere，自定义网站支持新增、修改和删除，点击卡片使用默认浏览器打开。
- 日志使用本地时区的 24 小时制，最新记录显示在最上方。

## 运行要求

- macOS 13.0 或更高版本
- Swift 5.9 或更高版本
- macOS 命令行开发工具

项目使用 AppKit、SwiftUI、CryptoKit 等系统框架，不依赖第三方软件包。

## 构建

```bash
./Scripts/build-app.sh
```

构建脚本会生成并签名 `DesktopWallpaper.app`：

```bash
open DesktopWallpaper.app
```

## 数据位置

- 壁纸文件：`~/Library/Application Support/DesktopWallpaper/Wallpapers`
- 添加时间：`~/Library/Application Support/DesktopWallpaper/AddedDates.json`
- 操作日志：`~/Library/Application Support/DesktopWallpaper/Wallpaper.log`
- 自定义网站：`~/Library/Application Support/DesktopWallpaper/Websites.json`

删除壁纸只会移除 App 壁纸库中的副本，不会删除用户原始图片。
