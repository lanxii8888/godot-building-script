# Ancient Architect

Godot 程序化建筑插件，提供 C++ 几何生成后端、参数面板和可在场景树中继续编辑的建筑构件。

当前开箱即用配置为 **Windows x64 + Godot 4.7.x**。仓库包含预编译 DLL、完整源码、八种建筑预设和可直接运行的演示工程，使用时无需自行编译。

![中式建筑预览](addons/ancient_architect/screenshots/first-render.png)

## 直接运行演示

1. 克隆或下载本仓库。
2. 在 Godot 项目管理器中导入根目录的 `project.godot`。
3. 等待首次资源导入完成，按 F6 运行预览场景，或按 F5 运行整个工程。

```powershell
git clone https://github.com/lanxii8888/godot-building-script.git
```

左右方向键或空格用于切换预设。按住鼠标左键拖动，或按 A / D，可以环绕查看建筑。

## 安装到自己的项目

1. 将仓库中的 `addons/ancient_architect` 整个文件夹复制到目标项目的 `addons` 目录。
2. 在「项目 → 项目设置 → 插件」中启用 Ancient Architect。
3. 打开一个 3D 场景，在停靠面板选择预设和参数，点击「生成到当前场景」。

生成结果是普通 Godot 节点。墙、窗、门、柱、屋面及装饰构件可以通过场景树、检查器和 3D 操纵器修改。

## 功能范围

- 中式预设包含客栈、商铺、楼阁、民居和厅堂。
- 欧式预设包含古典宫馆、穹顶公共建筑和简化哥特市政建筑。
- 支持尺寸、层数、开间、配色以及各建筑族的屋顶、门窗和装饰参数。
- 支持参数资源保存、实时更新、撤销重做，以及烘焙为独立场景。
- 原生几何后端使用 C++ GDExtension，编辑器面板和场景组装使用 GDScript。
- 插件不依赖宿主游戏的地图、场景和贴图。

## 兼容性与已知限制

- 当前预编译库仅在 Windows x64 / Godot 4.7.x 验证。其他系统、架构和 Godot 版本需要重新构建并测试。
- 建筑仍属于程序几何原型，特别是欧式建筑尚未实现复杂雕塑、精细窗花和写实材质。当前哥特预设的复杂度未达到慕尼黑新市政厅参考照片的程度。
- 实时更新可保留匹配构件的局部编辑。手动改名、删除或重排生成节点后，当前版本不能保证映射这些改动。重要版本可先烘焙保存。
- 编辑器集成断言通过，headless editor 退出时仍可能报告 RID/ObjectDB 清理警告。
- 每栋建筑的构件数量和三角形较多，整张地图的大规模布置性能尚未验证。

## 文档与验证

- [插件使用说明](addons/ancient_architect/README.md)
- [HTML 使用说明及测试报告](addons/ancient_architect/docs/usage-and-test-report.html)，下载后用浏览器打开
- [离线预览页](addons/ancient_architect/showcase/index.html)
- [C++ 后端构建方法](addons/ancient_architect/native/README.md)
- [构建验证记录](addons/ancient_architect/native/BUILD-VALIDATION.md)
- [贡献说明](CONTRIBUTING.md)
- [版本记录](CHANGELOG.md)

在仓库根目录运行以下命令，将 Godot 路径替换为本机安装位置。

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7-stable_win64_console.exe'
& $godot --headless --editor --path . --quit
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_generator.gd
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_european.gd
& $godot --headless --editor --path . --script res://addons/ancient_architect/tests/test_editor.gd
```

中式生成回归、欧式 29 组组合测试和编辑器集成测试均已在 Windows x64 / Godot 4.7 验证。

## 许可证

项目采用 [MIT License](LICENSE)，版权署名为 Ancient Architect contributors。
