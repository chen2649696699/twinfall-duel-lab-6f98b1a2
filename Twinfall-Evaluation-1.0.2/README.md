# 两把木刀同时落下　TWINFALL

**Godot 4.5.1 标准版　·　困难横版格斗开发题　·　单机　·　1.0.2**

两人各剩三点生命，相距两格。如果最后一刀在同一帧生效，调换节点顺序会改变谁赢吗？从山馆里的一场对练开始，再用停帧、读档与逐例对照找出答案。

![山馆步法练习](proof/frames/frame-start.png)

## 先试一刀

导入 `final/project.godot`，按 F5。无需网络、插件或用户账号。按 **3 → B**，两名剑士会停在双刀即将落下的一刻。按 **S** 保存，按 **N** 前进一步，检查平局和两人的命中框。按 **O → N** 再看一次。按 **1** 学习距离，按 **2** 对练，按 **4** 自由设定生命、硬直、站位和指令。按 **?** 查看全部按键。

|想做什么|入口|
|---|---|
|出题或交给开发者|[原始需求](REQUIREMENTS.md) · [起始工程](starter/project.godot) · [运行环境](ENVIRONMENT.md)|
|玩完整游戏|[参考成品](final/project.godot) · [首次试玩](AGENT_PLAY.md)|
|逐项验收|[评分与操作](AGENT_PLAY.md) · [需求与测试映射](TRACE.csv) · [实测命令与输出](proof/RUNS.md) · [原始日志](proof/replay.txt)|
|检查公平性|[同帧测试](final/tests/replay.gd) · [独立 Python 裁判](tests/oracle.py) · [6,912 组原始结果](proof/results.json) · [黑箱输入](proof/input.json)|
|查看过程|[制作和测试](design/DEVELOPMENT.md) · [改版与试玩反馈](design/ITERATIONS.md)|
|核对权利|[原创授权](LICENSES/ORIGINAL.md) · [逐文件来源](SOURCES.csv) · [校验脚本](verify_sources.py)|

向答题者分发时只使用学员包。完整包包含参考实现、评分过程、通关操作和实测答案。

## 复现

在原始解压目录先运行以下命令。Python 只使用标准库。编辑器可能添加缓存，请在校验来源后再打开工作副本。

```sh
python3 verify_sources.py
python3 check.py --package
python3 check.py
python3 check.py --negative
```

`check.py` 从环境变量 `GODOT` 或 PATH 寻找 Godot 4.5.1，详见[运行环境](ENVIRONMENT.md)。它检查引用和映射，复制两份独立工程到临时目录，执行冷启动，再将实际判定结果交给 Python 校对。负例模式仅改动临时副本。

仅做引擎回放时，进入 `final` 后执行以下命令。

```sh
godot --headless --path . --script res://tests/replay.gd
```

引擎内测检查六组测试和汇总。要确认 6,912 个输入元组都得到了独立核对，还需执行根目录的 `python3 check.py`。来源、程序测试和画面试玩分别核对。自动检查通过不替代按评分表查看成品。

## 关键画面

|从教学到胜局|落刀之前|两人同倒|晚挡判定|
|---|---|---|---|
|[查看胜局](proof/frames/frame-win.png)|[看停帧](proof/frames/frame-before.png)|[看结局](proof/frames/frame-draw.png)|[看判定台](proof/frames/frame-lab.png)|

运行时会使用系统可用字体。缺少中文字形时自动切换英文。使用 M 控制木击音效，B 只在同归预设中生效。所有动作和动效都由工程内代码绘制。
