# 运行环境

推荐使用 [Godot 4.5.1 stable 标准版](https://godotengine.org/download/archive/4.5.1-stable/)。选择对应系统的桌面程序。使用 GDScript 和 GL Compatibility。无需 .NET、插件、额外素材、登录或联网。Python 仅用于独立验收，推荐 CPython 3.12，全部为标准库。

## 打开工程

从项目管理器导入某个目录下的 `project.godot`，按 F5 运行。学员用 `starter`。评测版另含完整参考工程 `final`。两个项目各自独立，不能把整个交付目录当作一个 Godot 工程导入。

在终端将 Godot 可执行文件所在路径放入 `GODOT` 环境变量，或将其命名为 `godot` 并置于 PATH。macOS 安装到“应用程序”时可用下列命令。

```sh
export GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --version
"$GODOT" --path starter
```

Windows PowerShell 可将 `$env:GODOT` 设为下载的 exe 绝对路径，再执行 `& $env:GODOT --path starter`。Linux 通常可以直接用 `godot --path starter`。这些是等价命令。实测范围以表中记录为准。

## 复验基线

|组件|配置|
|---|---|
|实测系统|macOS 26.4，Apple Silicon，arm64|
|引擎|4.5.1.stable.official.f62fdbde1，标准版|
|画布|1600 × 900，默认 1280 × 720，16∶9 自适应|
|操作|键盘和鼠标，推荐至少 960 × 540，英文输入状态|
|语言|运行时优先使用已安装的中文字体，缺字自动切换英文，参考工程可用 Tab 切换|
|计时|固定每秒 60 个物理步，每 4 步结算一帧|
|独立验收|CPython 3.12.16，UTF-8，无 pip 依赖|

两个项目都使用相对资源路径。首次启动需允许引擎写入用户数据目录。编辑器可能生成 `.godot`、`.uid` 等本地文件。请先在未打开过的原始解压目录验证来源，再用副本编辑。源包不内置字体、Godot 可执行文件或 Python。

参考成品可在任何时候按 ? 看操作说明。使用英文可将 `-- --english` 追加到启动命令末尾。音效可用 M 关闭，关闭不影响逻辑。快照会写入对应工程的 `user://twinfall-frame-v1.bin`，只保留最近一次对局中暂停时的手动存档。结局后 S 不再写入，避免覆盖最后的可操作断点。若读到旧版的末帧存档，按 R 重开。测试使用单独的临时文件，不依赖个人试玩记录。
