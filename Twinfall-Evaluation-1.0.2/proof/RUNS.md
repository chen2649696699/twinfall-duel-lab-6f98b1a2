# 实测命令与原始输出

在解压后的验收包根目录执行。环境详见 [运行环境](../ENVIRONMENT.md)。以下命令使用本机已安装的 Godot 4.5.1 标准版和 CPython 3.12。先将 `GODOT` 设为可执行文件的绝对路径。每次复跑都使用全新的临时目录。

## 逐例数据

```sh
out="$(mktemp -d)"
"$GODOT" --version
python3.12 --version
"$GODOT" --headless --path final --script res://tests/replay.gd -- --report "$out/results.json"
python3.12 -IB tests/oracle.py "$out/results.json"
```

[本次终端输出](replay.txt) · [未经删行的结果](results.json)。数值为格子和逻辑帧，不计背景粒子的渲染年龄。

- `cases` 每行前 8 项依次为格距、换边、青岚生命、赤枫生命、青岚硬直、赤枫硬直、青岚指令、赤枫指令。换边为 1 时青岚在右。指令 0、1、2、3 分别为待机、近斩、长刺、格挡。
- 后 10 项依次为青岚剩余生命及硬直、赤枫剩余生命及硬直、两人各自打出的接触招式、双方各自是否晚挡、结果、双方判定区。接触值 0 表示未碰到。挡住也算接触。结果按青岚视角记录。判定区按最左格、宽度记录，宽度 0 为空。
- `extra.saves` 记录命中前各子相位、单步后的逻辑帧、赤枫生命和硬直、双方判定区。`extra.win` 依次记录帧号、两个位置、两人的生命和硬直、判定区、胜负。它按 30 个逻辑窗口取样，胜局冻结后保留原值。`tests` 对应 T1 至 T6。

## 导入、冷启动和反例

```sh
python3.12 -IB check.py --negative
```

[完整输出](checks.txt) 含工程导入、启动、学员起点核对、正常回放、独立裁判、存档结果比对和八个破坏性反例。

[起点检查](../tests/starting_point.gd) 在原始学员工程中用 D 移到相距 2 格，选择 J，并调用练习接口。原始输出中的 `actors unchanged=true events=0` 表示双方未受伤且没有接触事件，因而不能通过 R1、R2、R3、R4。`checkpoint empty=true` 表明尚无 R5 快照。`fixed step unchanged=true` 表明不会推进 R6 对战。此处只核验给出的起点，不能当成答题者的验收结果。学员包只提供题目、环境、起始素材和来源清单。

反例只作用于临时副本。另在原始解压目录运行 `python3.12 -IB verify_sources.py` 校验文件和授权声明。

## 窗口试玩

```sh
for rate in 30 60 120
do
    export CAPTURE="$(mktemp -d)"
    "$GODOT" --path final --audio-driver Dummy --resolution 1280x720 --fixed-fps "$rate" --script "$PWD/tests/visitor.gd"
done
```

[输入记录](input.json) · [30 帧](fps-30.txt) · [60 帧](fps-60.txt) · [120 帧](fps-120.txt) · [强制英文 60 帧](fps-en.txt)。本机采集还指定了窗口位置和超时帧上限，英文运行在末尾使用 `-- --english`。每轮保留独立目录，包中附 60 帧的十二张图和英文说明页。

实测三种时间表下，十二个采样点的顶部状态条和底部操作栏分别相同。不要把整张图用作跨机器的逐像素判据。渲染时点会影响落叶、衣摆和木屑，字体由系统决定。操作路径和得分依据见[试玩任务](../AGENT_PLAY.md)。正常胜局的黑箱图与引擎单元测试采用不同的输入时刻，两者都应取胜，胜利帧号可以不同。
