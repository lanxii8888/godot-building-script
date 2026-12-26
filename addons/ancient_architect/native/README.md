# C++ 生成后端

建筑几何由 `src/ancient_native_generator.cpp` 的 `aa::generate()` 生成。`register_types.cpp` 直接使用 Godot 导出的 GDExtension C 接口，注册 `AncientNativeGenerator.build()` 静态方法。欧式生成几何位于 `src/european_generator.inc`，由共享原语构建独立的墙体开间、拱券、屋顶、穹顶与塔楼网格。它接收 32 个数值参数并返回 `PackedFloat32Array`，旧的 16 参数调用仍可兼容，GDScript 接口负责把数据转换成可编辑 Godot 节点。

当前实现不依赖 `godot-cpp`，也不读取地图、云栖镇文档或其他插件。ABI 头文件从指定的 Godot 编辑器导出，保留 Godot 自带的版权与许可声明。

## Windows x64 构建

在 PowerShell 中提供本机 Godot 4.7 编辑器和 Zig 编译器路径。构建脚本本身不下载工具或依赖。

```powershell
& ./addons/ancient_architect/scripts/build_native.ps1 `
    -GodotExecutable 'C:/Tools/Godot/Godot_v4.7-stable_win64_console.exe' `
    -ZigExecutable 'C:/Tools/zig/zig.exe' `
    -BuildDirectory './build/architect-native'
```

请将示例中的 Godot 和 Zig 路径替换成本机安装路径，也可以把 Zig 加入 `PATH` 后省略 `-ZigExecutable`。

默认构建到 `native/build/windows-x64`。指定 `-BuildDirectory` 可把产物放在其他目录。产物包含 `bin/ancient_architect.dll`、相邻的 `.gdextension` 描述文件、从目标 Godot 导出的头文件，以及记录工具版本和 DLL SHA-256 的 `build-info.json`。编译缓存和头文件导出时的 Godot 用户设置均位于构建目录中。

脚本默认保留插件当前的 DLL。加入 `-Install` 才会把新 DLL 和描述文件复制回插件。安装前关闭正在加载该 DLL 的 Godot 进程，避免 Windows 文件占用导致复制失败。

## CMake 构建入口

CMake 3.20 及以上配合本机 C++17 工具链可使用同一份源码。

```powershell
cmake -S addons/ancient_architect/native -B build/architect-cmake `
    -DGODOT_EXECUTABLE=C:/Tools/Godot/Godot_v4.7-stable_win64_console.exe
cmake --build build/architect-cmake --config Release
cmake --install build/architect-cmake --config Release `
    --prefix ./addons/ancient_architect/native
```

已有 Godot 4.7.x 导出的头文件时，也可以用 `-DGODOT_GDEXTENSION_DIR=/path/to/header-directory` 代替 `GODOT_EXECUTABLE`。普通构建把库放在构建目录下的 `bin/`，显式执行安装命令才会覆盖插件库。

## 当前兼容范围

- 当前交付的 DLL 面向 Windows x86_64，已由 Godot 4.7 加载验证。只有 Godot 4.7.x 在此工程中实测过。
- 绑定层使用 64 位 Godot 数据布局，CMake 会拒绝 32 位构建。
- Godot 4.8 及更新版本、Godot 4.6 及更早版本、Godot 5、Linux 与 macOS 尚未验证。描述文件中的其他平台路径只是重新编译后的加载位置，发布包当前没有这些平台的二进制文件。
- `.gdextension` 与其模板统一使用 `compatibility_minimum = "4.7"`、`reloadable = false` 和相对库路径。
- 构建脚本将 Godot 限定为已经实测的 4.7.x。Zig 构建脚本在本机使用 Zig 0.13.0，当前验证结果见 `BUILD-VALIDATION.md`。
