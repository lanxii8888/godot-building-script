# Ancient Architect

Godot 程序化建筑编辑器插件。当前文件夹就是完整插件目录，可直接放入 Godot 项目的 `res://addons/ancient_architect`。

## 快速开始

1. 将本目录复制到项目的 `addons/ancient_architect`。
2. 在 Godot 打开「项目 → 项目设置 → 插件」，启用 **Ancient Architect**。
3. 打开一个 3D 场景，在 Ancient Architect 停靠面板选择预设，再点「生成到当前场景」。

生成结果是普通的 `Node3D` 场景树。每个 `MeshInstance3D` 构件都可以在场景树、检查器或 3D 视口中单独选择和编辑。完成后将场景保存到你的项目即可。

打开 `res://addons/ancient_architect/samples/demo.tscn` 可以运行内置预览。按左右方向键或空格切换预设，按住鼠标左键拖动可环绕查看。

## 当前开箱即用范围

- 随包附带的原生库适用于 **Windows x86_64 + Godot 4.7.x**，这是当前实际测试通过的配置。
- Linux、macOS、其他 CPU 架构和其他 Godot 版本需要为对应目标重新编译原生库。请参考 [`native/README.md`](native/README.md)。
- 不依赖其他 Godot 插件、地图数据、项目贴图或额外运行时包。

## 建筑类型

内置五种中式建筑和三种欧式建筑预设，包含古典宫馆、穹顶公共建筑和简化哥特市政建筑。欧式参数包括屋顶形式、矩形窗与拱窗、立面比例、颜色、装饰等级、柱式、老虎窗、烟囱、栏杆、山花，以及塔楼或穹顶比例。

当前几何属于程序化原型，立面开间会有重复感，复杂石雕、写实纹理和更多建筑体量组合仍待扩展。预览见 [`showcase/index.html`](showcase/index.html)，测试记录见[使用说明及测试报告](docs/usage-and-test-report.html)。

## 目录结构

- `building_spec.gd` 定义可保存和复用的建筑参数资源。
- `building_generator.gd` 根据参数生成可编辑的 `Node3D` 建筑树。
- `plugin.gd` 提供 Godot 编辑器停靠面板和场景接入。
- `native/` 保存 C++ GDExtension 源码与随包的 Windows x64 原生库。
- `presets/` 保存示例 `.tres` 参数预设。
- `samples/` 提供可运行的预览场景。
- `tests/` 包含生成器和编辑器集成测试。

插件不读取宿主项目的地图数据，也不依赖云栖镇项目路径。长度单位为米，X 轴表示宽度，正 Z 方向为正立面，Y 轴向上。

## 运行测试

将插件安装到 Windows x64 / Godot 4.7.x 测试项目的 `addons/ancient_architect` 后，在 PowerShell 中运行：

```powershell
$godot = 'C:/path/to/Godot_v4.7-stable_win64_console.exe'
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_generator.gd
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_european.gd
& $godot --headless --editor --path . --script res://addons/ancient_architect/tests/test_editor.gd
```

当前验证平台在编辑器测试退出时会报告一些 RID/ObjectDB 清理警告，详见测试报告及 [`native/BUILD-VALIDATION.md`](native/BUILD-VALIDATION.md)。

## 许可证

本插件按 MIT License 发布，完整条款见 [`LICENSE`](LICENSE)。公开发布前请核对版权归属和贡献者授权信息。
