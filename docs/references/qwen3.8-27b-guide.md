# Qwen3.8-27B Local — 客户端接入指南 (via llmlite)

## 模型信息

| 项 | 值 |
|---|---|
| 模型 ID (llmlite) | `qwen3.8-27b-local` |
| 后端 | 本地 mlx-dspark (:8084, dflash 推测解码) |
| 上下文窗口 | **262,144 tokens** (模型原生 `max_position_embeddings`；YaRN 未在 mlx-dspark 生效，勿信 524K) |
| max_input_tokens | **262,144** (网关硬上限；曾设 491,520，超限请求会霸占 GPU 整机降速，已修复) |
| max_output_tokens | 32,768 |
| 能力 | chat / function calling / reasoning / tool choice |
| 成本 | **免费** (本地部署) |

## 连接信息

| 项 | 值 |
|---|---|
| Base URL (本机) | `http://localhost:4000/v1` |
| Base URL (局域网) | `http://192.168.3.231:4000/v1` 或 `http://10.0.0.12:4000/v1` (Thunderbolt) |
| API Key | `sk-redacted` |
| 协议 | OpenAI 兼容 |

> ⚠️ 此 Key 同时授权 `qwen3.8-27b-local`、`muse-glimmer-30b-local` 与 `gemma-4-31b-dspark-local` 三个本地模型。

---

## 1. curl 快速测试

```bash
curl http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LAN_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "qwen3.8-27b-local",
    "messages": [{"role": "user", "content": "你好，用一句话介绍你自己"}],
    "max_tokens": 200
  }'
```

## 2. Python (openai SDK)

```python
from openai import OpenAI

client = OpenAI(
    base_url="http://localhost:4000/v1",
    api_key="sk-redacted",
)

resp = client.chat.completions.create(
    model="qwen3.8-27b-local",
    messages=[{"role": "user", "content": "你好！"}],
    max_tokens=200,
)
print(resp.choices[0].message.content)
```

## 3. Python (requests 直连)

```python
import requests

r = requests.post(
    "http://localhost:4000/v1/chat/completions",
    headers={"Authorization": "Bearer sk-redacted"},
    json={
        "model": "qwen3.8-27b-local",
        "messages": [{"role": "user", "content": "你好"}],
        "max_tokens": 200,
    },
    timeout=120,
)
print(r.json()["choices"][0]["message"]["content"])
```

## 4. Node.js

```bash
npm install openai
```

```javascript
import OpenAI from "openai";

const client = new OpenAI({
  baseURL: "http://localhost:4000/v1",
  apiKey: "sk-redacted",
});

const resp = await client.chat.completions.create({
  model: "qwen3.8-27b-local",
  messages: [{ role: "user", content: "你好" }],
  max_tokens: 200,
});
console.log(resp.choices[0].message.content);
```

---

## 长上下文使用建议

- 支持最长 **262,144** 输入（模型原生上限，网关已硬性拦截超限请求），但注意：
  - 50K tokens 输入 prefill 约需 **3 分钟**（本地 M 系芯片）
  - 长 prompt 建议使用 **streaming** 避免客户端超时
  - 客户端超时建议设 **300s+** 以覆盖长 prefill
  - ⚠️ **不要试图发送超过 262,144 tokens 的请求**：2026-08-27 曾有一个 353K 请求被服务器接受，单个巨型 MLX eval 霸占 GPU **30+ 分钟**，导致同机 gemma-26b/12b 全部降速到 1-3 tok/s。网关层现在会拒绝（LiteLLM `max_input_tokens: 262144`）。

### 流式示例 (Python)

```python
from openai import OpenAI

client = OpenAI(base_url="http://localhost:4000/v1", api_key="sk-redacted")

stream = client.chat.completions.create(
    model="qwen3.8-27b-local",
    messages=[{"role": "user", "content": "讲一个故事"}],
    max_tokens=1000,
    stream=True,
)
for chunk in stream:
    delta = chunk.choices[0].delta.content
    if delta:
        print(delta, end="")
```

---

## 官方最佳实践（来自 Qwen3.8-27B 官方模型卡）

### 1. 采样参数（官方推荐两套）

| 模式 | temperature | top_p | top_k | min_p | presence_penalty | repetition_penalty |
|---|---|---|---|---|---|---|
| Thinking 模式 | 1.0 | 0.95 | 20 | 0.0 | 0.0 | 1.0 |
| Instruct（非思考）模式 | 0.7 | 0.80 | 20 | 0.0 | 1.5 | 1.0 |

- 本服务器默认值（`temperature=1.0, top_p=0.95, top_k=20`）即官方 Thinking 模式推荐值，无需改动。
- 需要直接回答（非思考）时，可在请求中传 `temperature=0.7, top_p=0.80`（若同时关闭思考，见下节）。
- `presence_penalty` 可在 0–2 之间调高以减少无限重复；过高偶尔会导致语言混杂和轻微性能下降。

### 2. 思考模式控制

- 默认 **thinking 开启**。关闭方式（本地部署，非 Qwen Cloud）：
  ```python
  extra_body = {"chat_template_kwargs": {"enable_thinking": False}}
  ```
- **保留思考**：默认 `preserve_thinking=True`，会保留历史消息中所有思考块（完整推理轨迹），对 agent 场景有益，且优化 KV 缓存利用率。只想保留最近一条的思考块时：
  ```python
  extra_body = {"chat_template_kwargs": {"preserve_thinking": False}}
  ```
- 思考深度可用 `reasoning_effort`（low / medium / high / xhigh）调节 — 本服务器已支持（`supports_reasoning_effort: true`）。

### 3. 输出长度（agent 场景建议）

官方在 1M 上下文内建议：
- Reasoning Content 输出上限：**262,144 tokens**
- Final Response 输出上限：**131,072 tokens**

> ⚠️ 本服务器硬上限为 **32,768 tokens**（mlx-dspark `--max-tokens-cap` 默认值，服务端强制 clamp）。如需更长的 agent 输出，重启时加 `--max-tokens-cap 131072`（262,144 输入 + 131,072 输出 = 393,216 超模型窗口，需相应调低 `max_input_tokens` 并在网关同步）。

### 4. YaRN / 1M 上下文（官方声明 vs 本机实际）

- **官方**：原生 262,144 上下文，可通过 **YaRN（RoPE scaling）扩展至 1M**——但需部署方显式注入（vLLM: `--hf-overrides '{"text_config": {"max_position_embeddings": 1010000}}'`），且需真正实现 RoPE scaling。
- **本机 mlx-dspark 实际**：**YaRN 未生效**。服务器虽以 `--context-window 524288` 启动（接收窗口），但模型前向仍用 262,144 的 RoPE——transformers 在超限时警告 `Token indices sequence length is longer than the specified maximum sequence length`，且超限请求会引发 GPU 霸占事故（见上文）。
- **mlx-vlm 同样不支持**：qwen3_5 的旋转嵌入调用处不传 `rope_scaling`（需改 `language.py` 的 `Qwen3_5RotaryEmbedding` 调用 + 注入配置）。
- **结论**：当前 262,144 是三个运行时（mlx-dspark / mlx-vlm / 网关）共同的正确上限。想要真正的 1M，需要先实现 YaRN（工程改动），不能只改数字。

---

## Claude Code 集成最佳实践（来自 mlx-dspark 仓库）— 已应用到本服务器

**启动命令（当前生效配置）:**
```bash
mlx-dspark serve --model Qwen3.8-27B-8bit --mode dflash \
  --drafter Qwen3.8-27B-DFlash2 --host 0.0.0.0 --port 8084 --api-key sk-1234 \
  --context-window 524288 --kv-bits 8 --no-thinking
```
> 注意：registry 自动解析无法找到本地 drafter（会尝试从 HF 下载 `incoai/Qwen3.8-27B-DFlash2`），必须显式传 `--mode dflash --drafter <本地路径>`。
> ⚠️ `--context-window 524288` 只是**接收窗口**（服务器不会拒绝更大的请求），模型实际能力 262,144——网关层 `max_input_tokens: 262144` 是真正的安全阀，改动启动命令时务必保持网关上限 ≤ 模型真实上限。

### 1. Claude Code 连接方式（Anthropic 线协议，服务器原生支持）

```bash
export ANTHROPIC_BASE_URL=http://127.0.0.1:8084       # 或经 LiteLLM :4000
export ANTHROPIC_AUTH_TOKEN=sk-1234
export ANTHROPIC_MODEL=Qwen3.8-27B-8bit
export ANTHROPIC_SMALL_FAST_MODEL=<同一模型>          # 后台任务（标题等）也用同一模型
```

或使用无侵入式启动器（环境只作用于该进程，退出即恢复，不改 shell profile/settings.json）：
```bash
# 本机服务器在 :8084（默认 :8080 会报 "no mlx-dspark server"）：
mlx-dspark claude --url http://127.0.0.1:8084 --api-key sk-1234 -- --continue
```
`--print-env` / `--print-settings` 可查看原始导出或项目级 `settings.local.json` 配置块（`--print-env` 需同样带上 `--url`/`--api-key`，否则默认找 :8080 报错）。

### 2. 需要关闭思考以获最大 agent 速度（已应用）

Claude Code 每次请求都携带 **~18–26k tokens** 的系统提示 + 工具 schema，prefill 占主导。实测（M4 Pro，同一修复任务）：

| 配置 | 墙钟 | 输出 tokens |
|---|---|---|
| 思考开启 | 3:17 | 2762 |
| `--no-thinking` | ~2:20 | 169 |

模型会在每次工具调用前思考——`thinking: {"type": "disabled"}` 可逐请求关闭；`--no-thinking` 是服务器级默认。本服务器已设 `--no-thinking`（仍可在单个请求中用 `thinking: {"type": "enabled"}` 开启深度思考）。Gemma-4 上此 flag 无效果（其模板默认不思考）。

### 3. 前缀缓存必须保持开启（已应用）

- Claude Code 每次请求都重新发送系统提示 → **前缀缓存复用是决定性因素**，优先于 drafter 接受率（实测：Qwen3-8B 接受率仅 3.01 但靠复用跑出 2:20；Ornith 接受率 5.07 但无复用 → 4:10）。
- 本服务器 `prefix cache: checkpoint` 启用中（rungs 复用已实测 ~147k tokens）。冷服务器的第一个请求是最慢的；0.10.1+ 已支持跨会话 rungs 复用。

### 4. 其他注意事项

| 事项 | 说明 |
|---|---|
| 用工具调用型模型 | 这是 agent 优先场景，Qwen3.8-27B 满足（function calling 已验证） |
| 上下文超长 | 服务器以 Claude Code 可识别的 "context limit" 措辞拒绝 → 客户端自动压缩并重试而非崩溃 |
| 连接稳定性 | keep-alive 每 15s 发送（长 prefill 不 idle 超时）；客户端断开即停止生成（"服务器卡死但 /health 正常" 故障模式已修复） |
| 备选客户端 pi | 系统提示仅 ~1.5k tokens（Claude Code 的 1/10）→ 同硬件同任务 ~6s 级别，若追求极致速度可考虑 |

### 5. 长会话（resume / 长时间 agent 任务）必须用 qwen3.8-27b-local ⚠️

**关键差异：不同引擎的前缀缓存能力完全不同（本机实测）：**

| 后端 | 第 1 次调用（冷） | 第 2 次同前缀调用 | 前缀复用 |
|---|---|---|---|
| **mlx_vlm**（26B/12B/gemma-31B） | 2.1 s | 1.8 s（`cached=0`） | ❌ **无** |
| **mlx-dspark**（qwen3.8-27b-local） | 9.8 s | **0.1 s** | ✅ **快 100×** |

- Claude Code **每一轮都会重发完整 transcript**（系统提示 + 历史消息）。mlx_vlm 无跨请求前缀复用 → 长会话每轮都要**重新 prefill 全部上下文**。
- 实测：98,872 tokens 的 resume 会话在 26B 上 TTFT ≈ **98 秒/轮** → Claude Code 请求超时，出现 "Waiting for API response · will retry in 2m 35s · check your network"（**不是网络问题**，是 prefill 太慢）。
- qwen3.8-27b-local（mlx-dspark checkpoint 前缀缓存）首次调用后，后续每轮 prefill ≈ **0.1 s**，无论会话多长。

**结论/用法：**
- 长会话（`--resume`、agent 长任务）**主模型固定用 `qwen3.8-27b-local`**（`icode` 别名已默认）。
- 同一会话内可用 `/model <id>` 切换后端（transcript 在客户端，切换 = 新后端重新 prefill 一次）；但切到 mlx_vlm 后**每轮都会重新 prefill**，长会话不适用。
- 26B/12B 适合短会话/单发任务（decode 快、多模态），长会话请切回 qwen3.8。
- `icode` 别名（~/.bash_profile）：`ANTHROPIC_MODEL=qwen3.8-27b-local`（主模型），`CLAUDE_CODE_SUBAGENT_MODEL=qwen3.8-27b-local`（子代理），`SONNET/HAIKU=gemma-4-12b-mtp-local`（后台任务/轻量）。

---

## 常见问题

| 问题 | 解决 |
|---|---|
| `401 Unauthorized` | 检查 Authorization 头是否带 `Bearer sk-redacted` |
| `404 model not found` | 确认 model 字段是 `qwen3.8-27b-local`（不是服务器内部名 `Qwen3.8-27B-8bit`） |
| 请求超时 | 长上下文请用 stream，超时设 300s+ |
| 局域网连不上 | 确认在 `192.168.3.x` 或 Thunderbolt `10.0.0.x` 网段，防火墙放行 4000 |
| `402` / 预算 | 本地模型免费，但 Key 有模型白名单限制，只能调 qwen3.8-27b-local |

---

# Muse-Glimmer-30B Local — 客户端接入指南 (via llmlite)

## 模型信息

| 项 | 值 |
|---|---|
| 模型 ID (llmlite) | `muse-glimmer-30b-local` |
| 后端 | 本地 mlx_vlm (:8082) + DFlash 草稿模型 (block size 16 推测解码) |
| 上下文窗口 | **131,072 tokens** (原生, 官方标注 131,072+) |
| max_input_tokens | 114,688 |
| max_output_tokens | 16,384 |
| 能力 | chat / **vision (文本+图片输入)** / function calling / reasoning / tool choice |
| 成本 | **免费** (本地部署) |

> 官方规格要点: Dense 29.6B, 52 层, 滑动窗口注意力 **2048** ([Local×3, Global] 交替, RoPE 仅局部层), 每图最多 **4,096** 视觉 tokens。默认温度 1.0 / top_p 0.95 / top_k **64**。

## 连接信息

| 项 | 值 |
|---|---|
| Base URL (本机) | `http://localhost:4000/v1` |
| Base URL (局域网) | `http://192.168.3.231:4000/v1` 或 `http://10.0.0.12:4000/v1` (Thunderbolt) |
| API Key | `sk-redacted` |
| 协议 | OpenAI 兼容 |

> ⚠️ 此 Key 与其他本地模型共用同一个 key（`sk-redacted`），同时授权 `qwen3.8-27b-local`、`muse-glimmer-30b-local` 与 `gemma-4-31b-dspark-local`。

---

## 1. curl 快速测试（文本）

```bash
curl http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LAN_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "muse-glimmer-30b-local",
    "messages": [{"role": "user", "content": "你好，用一句话介绍你自己"}],
    "max_tokens": 200
  }'
```

## 2. Python (openai SDK)

```python
from openai import OpenAI

client = OpenAI(
    base_url="http://localhost:4000/v1",
    api_key="sk-redacted",
)

resp = client.chat.completions.create(
    model="muse-glimmer-30b-local",
    messages=[{"role": "user", "content": "你好！"}],
    max_tokens=200,
)
print(resp.choices[0].message.content)
```

## 3. 图片输入（Vision）

```python
import base64
from openai import OpenAI

client = OpenAI(base_url="http://localhost:4000/v1", api_key="sk-redacted")

with open("photo.jpg", "rb") as f:
    b64 = base64.b64encode(f.read()).decode()

resp = client.chat.completions.create(
    model="muse-glimmer-30b-local",
    messages=[
        {
            "role": "user",
            "content": [
                {"type": "text", "text": "描述这张图片"},
                {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}},
            ],
        }
    ],
    max_tokens=500,
)
print(resp.choices[0].message.content)
```

> 每张图最多 4,096 视觉 tokens；多图请控制数量并配合长超时。

## 4. Node.js

```bash
npm install openai
```

```javascript
import OpenAI from "openai";

const client = new OpenAI({
  baseURL: "http://localhost:4000/v1",
  apiKey: "sk-redacted",
});

const resp = await client.chat.completions.create({
  model: "muse-glimmer-30b-local",
  messages: [{ role: "user", content: "你好" }],
  max_tokens: 200,
});
console.log(resp.choices[0].message.content);
```

---

## 长上下文使用建议

- 窗口上限 ~**131K**（输入 114,688 + 输出 16,384 = 131,072）。
- 本机实测 prefill ≈ **222 tok/s**（decode ≈ 37 tok/s，含 DFlash）→ 50K tokens 输入约需 **4 分钟**，请务必使用 **streaming** 并把客户端超时设为 **300s+**。
- 官方未提供 YaRN 之类的上下文扩展配方（滑动窗口架构），131K 即实用上限。

## 官方最佳实践（来自 Muse-Glimmer-30B 官方模型卡）

### 1. 采样参数（官方唯一推荐）

| temperature | top_p | top_k |
|---|---|---|
| 1.0 | 0.95 | **64** |

（注意与 qwen3.8 不同：top_k 官方推荐 64，且无第二套非思考参数。）

### 2. 推理强度（Reasoning Strength）

- Muse 的思考强度**不是请求参数**，而是通过 **system prompt** 控制：
  ```
  Reasoning strength: high
  ```
- 支持级别: `low` / `medium` / `high` / `xhigh`。
- 官方建议复杂问题求解、编码和 agent 任务用 `high` 或 `xhigh`。

### 3. 本地部署优化（官方）

- 官方目标：4-bit 量化后语言模型 < 20 GB，24–32 GB 显存/内存即可同时跑模型 + KV + 视觉编码器 + DFlash 草稿。
- 量化损失（官方测得的基准平均退化）：K-Quant-Dynamic 0.2% / K-Quant-17GB 1.0%。

---

## 常见问题

| 问题 | 解决 |
|---|---|
| `401 Unauthorized` | 检查 Authorization 头是否带 `Bearer sk-redacted`（与 qwen3.8 共用同一 key） |
| `404 model not found` | 确认 model 字段是 `muse-glimmer-30b-local`（不是服务器内部名 `Muse-Glimmer-30B-8bit`） |
| 请求超时 | 长上下文/多图请用 stream，超时设 300s+ |
| 局域网连不上 | 确认在 `192.168.3.x` 或 Thunderbolt `10.0.0.x` 网段，防火墙放行 4000 |
| 图片不识别 | 用 `image_url` + base64 data URI（见上文示例），模型 id 必须带 `-local` 后缀 |

*来源: meta-models/Muse-Glimmer-30B 官方模型卡 (HF), mlx-community 转换说明, 本机实测 (M3 Ultra, Aug 2026)。*
