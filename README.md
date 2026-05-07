# 信道编码 BER 蒙特卡洛仿真测试平台

基于 MATLAB 的通用信道编码误码率（BER）蒙特卡洛仿真框架，支持任意编码方案的便捷接入与快速验证。

---

## 目录

- [数据结构](#数据结构)
- [最大程度并行](#最大程度利用CPU)
- [加噪方式](#加噪方式)
- [自动保存](#自动保存)
- [早停机制](#早停机制)
- [绘图](#绘图)
- [基准比较 Q 函数](#基准比较-q-函数)

---

## 数据结构

### `encoders` — 编码方案结构体数组

每个元素是一个结构体 `struct`，描述一种编码方案。核心函数 `Channel_Coding_BER_Testbench` 自动校验以下字段的完整性与合法性：

| 字段 | 类型 | 说明 |
|------|------|------|
| `.name` | `string` / `char` | 方案名称，用于日志输出和图例 |
| `.blockK` | 标量 | 信息比特长度 |
| `.blockN` | 标量 | 编码后码字长度 |
| `.rate` | 标量 | 码率 `= blockK / blockN` |
| `.encFunc` | `function_handle` | 编码函数，`@(msg) -> codeword` |
| `.decFunc` | `function_handle` | 译码函数，`@(rxData) -> msg_hat` |
| `.decisionType` | `'soft'` 或 `'hard'` | 译码器预期的判决输入类型 |

**示例**（详见 `main.m`）：

```matlab
convSoft.name = '卷积码(171,133)软判决';
convSoft.encFunc = @(x) convenc(x, poly2trellis(7,[171 133]));
convSoft.decFunc = @(y) vitdec(y, poly2trellis(7,[171 133]), 42, 'trunc', 'unquant');
convSoft.rate = 1/2;
convSoft.decisionType = 'soft';
convSoft.blockK = 64;
convSoft.blockN = 128;
```

多个方案可通过数组组合：

```matlab
encoders = [convSoft, hamming, ldpc];
```

### `BER_results` — 仿真结果矩阵

大小为 `numSchemes × length(EbN0dB)`，每个元素为对应方案在对应信噪比下的 BER 估值。

---

## 最大程度利用CPU

### 并行池自动配置

```matlab
nCores = feature('numCores');
parpool(min(nCores, 16));
```

启动时自动检测物理 CPU 核心数，开启不超过 16 个 worker 的并行池，无需手动指定。

### `parfor` 批次化仿真

- **外层 `while`**：以 `batchSize = 200` 为粒度累积统计，每批次在 `parfor` 中并行处理。
- **内层 `parfor`**：每个 worker 独立完成 **生成 → 编码 → 调制 → 加噪 → 解调 → 译码 → 统计** 全流程，`batchErrs` 数组作为归约变量自动聚合。
- **函数句柄本地化**：`parfor` 前将 `enc.encFunc`、`enc.decFunc`、`enc.decisionType` 提取为局部变量，避免每次迭代重复结构体字段寻址。

### 可扩展 batch 大小

`batchSize` 在函数开头定义（默认 200），可根据 CPU 核心数和码长调整：

- 码长短/worker 多：可增至 500–1000
- 码长长/worker 少：保持 100–200

---

## 加噪方式

采用标准 AWGN 信道模型，严格遵循等效基带 BPSK 传输模型。

### 调制映射

```matlab
tx_signal = 1 - 2 * codeword;   % 0 → +1, 1 → -1
```

### 噪声标准差

给定码率 `R` 和每比特信噪比 `Eb/N0`（线性值），噪声标准差为：

$\sigma = \sqrt{\frac{1}{2R \cdot (E_b/N_0)}}$

对应 `MATLAB` 实现：

```matlab
snr_linear = 10^(EbN0dB / 10);
sigma = sqrt(1 / (2 * R * snr_linear));
rx_signal = tx_signal + sigma * randn(1, N);
```

### 解调模式

- **软判决**：计算对数似然比 \( LLR = 2r_x / \sigma^2 \)，直接送入译码器。
- **硬判决**：`rxData = double(rx_signal < 0)`，输出 `double` 类型 0/1 序列（避免 `logical` 类型兼容问题）。

---

## 自动保存

### 保存路径

所有仿真结果统一存入 `Simulation_Results/` 目录。

### 文件名规则

```
BER_Sim_YYYYMMDD_HHmm.mat
```

示例：`BER_Sim_20260507_1452.mat`

时间戳通过 `datetime('now', 'Format', 'yyyyMMdd_HHmm')` 生成。

### 保存内容

MAT 文件包含三个变量：

| 变量 | 说明 |
|------|------|
| `BER_results` | 当前全部方案的 BER 矩阵 |
| `EbN0dB` | 信噪比向量（与输入一致） |
| `encoders` | 编码方案结构体数组（含仿真完成的方案） |

### 保存时机

**每完成一个编码方案**后立即增量保存，避免中途崩溃导致全部丢失。

---

## 早停机制

每个信噪比点采用双停止条件：

1. `totalErrs >= maxNumErrs`：收集到足够错误数，统计置信度达标，停止当前 SNR
2. `totalBits >= maxNumBits`：达到最大仿真比特数上限，防止低 SNR 下无限运行

### 信噪比遍历的早停

如果某个 SNR 点跑满 `maxNumBits` 后仍**零错误**（BER = 0），则表明后续更高 SNR 也必定接近零错误，**直接 `break` 跳出内层 SNR 循环**，进入下一个编码方案。

```matlab
if totalErrs == 0
    break;   % 跳过该方案之后的所有 SNR 点
end
```

---

## 绘图

`BER_Plot.m` 负责结果可视化，支持两种模式：

### 自动模式（推荐）

```matlab
BER_Plot(true);
```

自动读取 `Simulation_Results/` 下最新保存的 `.mat` 文件（按修改时间降序）。

### 手动模式

```matlab
BER_Plot(false);
```

弹出文件选择对话框，手动指定 `.mat` 文件。

### 绘图特征

- **纵轴**：对数坐标（`semilogy`）
- **横轴**：`Eb/N0 (dB)`
- **基准曲线**：未编码 BPSK 理论 BER，黑色虚线
- **编码方案曲线**：每种方案使用不同颜色（`winter` 色图）+ 不同标记
- **网格**：主网格 + 次网格（`YMinorGrid = 'on'`）
- **图例**：自动生成，含 `'Uncoded BPSK (Theory)'` 基准及各编码方案名称
- **自动导出**：绘图后自动保存 PNG 到 `Simulation_Results/Plot_xxxxx.png`

---

## 基准比较 Q 函数

BER 曲线图中默认包含**未编码 BPSK 理论 BER** 作为基准：

```matlab
semilogy(EbN0dB, qfunc(sqrt(2 * 10.^(EbN0dB/10))), 'k--');
```

该曲线对应 AWGN 信道下 BPSK 调制的理论误比特率：

$P_b = Q\left(\sqrt{\frac{2E_b}{N_0}}\right)$

其中 \($ Q(x) = \frac{1}{\sqrt{2\pi}} \int_x^\infty e^{-t^2/2} dt$ \) 为高斯 Q 函数。

通过对比各编码方案曲线与该基准，可直观评估**编码增益**。

---

## 工作流程

```
main.m
  │
  ├─ 定义 encoders 结构体数组
  ├─ 指定 EbN0dB 范围
  ├─ 调用 Channel_Coding_BER_Testbench()
  │     ├─ 输入校验
  │     ├─ 启动并行池
  │     ├─ for 每个编码方案
  │     │   └─ for 每个 SNR 点 (含早停)
  │     │       └─ while 循环 + parfor 批处理
  │     └─ 增量保存 .mat
  └─ 调用 BER_Plot()
        └─ 加载最新 .mat → 绘图 → 导出 PNG
```
