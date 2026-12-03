# Gemma-4-31B DSpark Local — 已关停（2026-08-28 起停用，仅供历史参考）

> ⚠️ **状态：已按用户要求关停（2026-08-28）**。服务不再运行（8085 端口已释放），**请勿重启**。LiteLLM 路由 `gemma-4-31b-dspark-local` **保留在 config.yaml 中不删除**，但任何发往该路由的请求会因上游不可达而失败——客户端请勿使用。
>
> 原因（客户端 2026-08-28 反馈）：doc2graph 等实际负载以 **vision 为主**（视觉塔只在 mlx_vlm 侧），**无跨请求共享前缀**（前缀缓存无收益），且切 31B 会**破坏基准 parity**。因此 31B 前缀缓存路由对当前工作负载不适用。

## 模型信息（历史）

| 项 | 值 |
|---|---|
| 模型 ID (llmlite) | `gemma-4-31b-dspark-local`（路由保留，服务已停） |
| 后端 | 本地 mlx-dspark (:8085) + DSpark speculator |
| 上下文窗口 | **262,144 tokens** |
| max_input_tokens | 229,376 |
| max_output_tokens | 32,768 |
| 能力 | chat / function calling / reasoning / tool choice（**纯文本**，无视觉） |
| 成本 | **免费** (本地部署) |

## 当前分流规范（2026-08-28 更新，以此为准）

| 负载 | 应发往 | 理由 |
|------|--------|------|
| **纯文本长会话（73K+）** | **`qwen3.8-27b-local`（8084）** | mlx-dspark dflash 引擎带前缀缓存；27B 质量好于 12b；纯文本首选 |
| 视觉/多模态（doc2graph 等） | `gemma-4-26b-mtp-local` / `gemma-4-12b-mtp-local` | mlx_vlm 有视觉塔；大 prompt 全量 prefill 属预期行为（客户端 2026-08-28 确认） |

**⚠️ 长纯文本不能发 12b/26b**：mlx_vlm 无前缀缓存，73K tokens 每轮全量 prefill ≈ **2.5-4 分钟**（实测 163s-230s），且独占 GPU 拖慢同机所有模型。**纯文本长请求一律走 qwen 8084。**

## 历史性能实测（2026-08-28, M3 Ultra, 关停前数据）

- 单请求 decode ~13-16 tok/s（dense 31B 全激活，比 26B MoE 慢 ~3.3×，但质量更高）
- 前缀缓存命中后 prefill ~1.99s（vs 冷 7.48s）
- 31B 是 **dense** 架构 → DSpark 接受率好（12b dense 规律）

如需恢复（仅供未来决策参考）：`mlx-dspark serve --model /Users/russell/workspace/models/Google/gemma-4-31b/gemma-4-31b-it-mixed_4_8 --mode dspark --drafter /Users/russell/workspace/models/Google/gemma-4-31B/gemma-4-31B-it-speculator.dspark --host 0.0.0.0 --port 8085 --api-key sk-1234 --context-window 262144 --no-thinking`（tmux 会话 `dspark-gemma31b`，日志 `/tmp/dspark-gemma31b.log`）。

---

# Gemma-4-26B-A4B Local — 客户端接入指南 (via llmlite)

## 模型信息

| 项 | 值 |
|---|---|
| 模型 ID (llmlite) | `gemma-4-26b-mtp-local` |
| 后端 | 本地 mlx_vlm (:8086) + Google MTP 草稿 (bs=6) |
| 上下文窗口 | **262,144 tokens** |
| max_input_tokens | 229,376 |
| max_output_tokens | 32,768 |
| 能力 | chat / **vision (文本+图片)** / function calling / reasoning / tool choice |
| 成本 | **免费** (本地部署) |

> 官方规格要点: **26B 总参数 / ~3.8B 活跃 (A4B)** MoE, 128 experts (top-8 路由), 30 层, 滑动窗口注意力 **1024** ([Local×5, Global] 交替, Global 层 proportional RoPE), GQA 8 KV heads, 每图 4,096 视觉 tokens。

## 连接信息

| 项 | 值 |
|---|---|
| Base URL (本机) | `http://localhost:4000/v1` |
| Base URL (局域网) | `http://192.168.3.231:4000/v1` 或 `http://10.0.0.12:4000/v1` (Thunderbolt) |
| API Key | `sk-redacted` |
| 协议 | OpenAI 兼容 (经 LiteLLM 桥接, Claude Code 的 /v1/messages 也可用) |

> 此 Key 与 muse / 12B 等本地模型共用。

---

## 1. curl 快速测试（文本）

```bash
curl http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LAN_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemma-4-26b-mtp-local",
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
    model="gemma-4-26b-mtp-local",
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
    model="gemma-4-26b-mtp-local",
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
  model: "gemma-4-26b-mtp-local",
  messages: [{ role: "user", content: "你好" }],
  max_tokens: 200,
});
console.log(resp.choices[0].message.content);
```

---

## Claude Code 接入

```bash
ANTHROPIC_BASE_URL=http://127.0.0.1:4000 \
ANTHROPIC_AUTH_TOKEN=sk-redacted \
ANTHROPIC_MODEL=gemma-4-26b-mtp-local claude
```
或会话内 `/model gemma-4-26b-mtp-local`。工具调用（tool_use/tool_result）与多轮历史经网关桥接已验证可用。

> ⚠️ **长会话限制**: 26B 走 mlx_vlm 引擎，**无跨请求前缀缓存** —— Claude Code 每轮重发完整 transcript 时都会重新 prefill。实测 98k 会话每轮 TTFT ≈ 98s → 客户端超时。**长/恢复纯文本会话请用 `qwen3.8-27b-local`（8084）**——mlx-dspark 前缀缓存，73K transcript 秒级复用；26B 适合短会话与多模态单发任务（视觉负载，客户端 2026-08-28 确认）。

---

## 基准与 A/B 结果（2026-08-25, M3 Ultra, 本机实测）

### MTP vs DSpark（同一 8-bit 目标, full eval, 无争用）

| 指标 | MTP (bs=6, 保留) | DSpark (cap2, 已关闭) |
|---|---|---|
| Decode 吞吐 | **105.6 t/s** | 52.2 t/s (v1: 44.9) |
| TTFT (warm) | **126 ms** | 538 ms |
| Math (GSM8K) | 20%* | 20%* |
| Code (HumanEval) | 100% | 100% |
| Agent (JSON) | 100% | 100% |
| IFEval | 75% | 75% |
| Overall | 78.6% | 78.6% |

\* GSM8K 20% 为评测器严格匹配所致（思考型输出），两变体一致，非模型能力差异。

**结论:** 同权重同质量，MTP 在 MoE 上胜出 2.04×（DSpark block7 头在此 8-bit MoE 上接受率低）。**保留 MTP**, DSpark 已关闭。参考: mlx-dspark README 对该对的实测 1.27×（`--max-draft 2 --no-lookup-drafts`）。

### 已知问题与修复（2026-08-27）

- **并发混合 batch 崩溃（已修复，26b/12b 均已重启生效）**: 当 **≥2 个图像请求 + ≥1 个纯文本请求** 同批 prefill 时，mlx-vlm 的 `_merge_prefill_prompt_kwargs` 只合并含图像的行的 `mm_token_type_ids`，导致 attention mask batch 数不匹配 → `[broadcast_shapes] Shapes (4,1,N,N) and (3,1,N,N) cannot be broadcast` → 整个 batch 500（**所有在途请求一起失败**）。
  - 根因在 `mlx_vlm/generate/ar.py`（cold prefill 与 APC warm-restore 两处合并点），**纯文本+1 图像**时还会静默错误应用图像 overlay（潜在正确性问题）。
  - 修复：合并时缺失行补零行（零行 = 全文本 token，overlay 为恒等，语义正确）。补丁在本地 mlx_vlm fork（editable 安装），**重启 26b/12b 生效**——2026-08-27 已全部重启，12b 曾累计 2212 次此错误，现已归零。
  - 升级 PyPI 0.6.17 **不修复**（该处代码逐字节相同）。
  - 症状识别：日志中 `ERROR - Chat completion generation failed: [broadcast_shapes] ...` + `Traceback` + `500 Internal Server Error`。

- **MTP 并发降速（已用服务器级限流修复）**: mlx_vlm MTP 在并发时 decode 急剧退化。实测（26b 重启后 445 个完成请求）：
  | in_flight | 样本 | avg decode | 总吞吐 |
  |---|---|---|---|
  | 1 | 395 | **65.9 tok/s** | 65.9 |
  | 2 | 26 | 7.7 tok/s | 15.4 |
  | 3 | 24 | 3.2 tok/s | 9.6 |
  **并发越少总吞吐越高**——多路并发不增吞吐，只增延迟（MTP 投机解码在 batch 下基本失效，非简单 GPU 共享）。
  - **修复**：12b/26b 服务器已加 `--max-num-seqs 2`（mlx_vlm 服务器级并发上限，in_flight 封顶 2，超出排队）。⚠️ 注意：LiteLLM 的 `max_parallel_requests` 是 **client 级**参数，**不限制服务器并发**——不要用 LiteLLM 配这个，要改 mlx_vlm 启动参数。
  - 客户端建议：**单个服务器并发 ≤2**；重试用指数退避（30s→60s→120s + jitter），避免重试风暴加剧并发；大图集任务按 20-30 图/批拆分，单批失败只重跑该批；**流式请求**（stream=true）让客户端尽早拿到首 token，避免非流式 200s+ 无响应被误判超时。

### 部署要点

- 目标: `gemma-4-26b-a4b-it-8bit` (26 GB, 本地 8-bit)
- MTP 草稿: `gemma-4-26B-A4B-it-assistant-bf16` (801 MB, 原生 MLX 加载, 无需转换)
- DSpark 草稿 (备用): `gemma4-26b-a4b-dspark` (vLLM speculators 格式, mlx-dspark 自动翻译; 建议 `--max-draft 2 --no-lookup-drafts`)

---

## 常见问题

| 问题 | 解决 |
|---|---|
| `401 Unauthorized` | 检查 Authorization 头是否带 `Bearer sk-redacted` |
| `404 model not found` | 确认 model 字段是 `gemma-4-26b-mtp-local`（不是服务器内部路径名） |
| 请求超时 | 长上下文请用 stream；**纯文本长会话请用 qwen3.8-27b-local（8084，前缀缓存）** |
| 图片不识别 | 用 `image_url` + base64 data URI（见上文示例） |
| 局域网连不上 | 确认在 `192.168.3.x` 或 Thunderbolt `10.0.0.x` 网段，防火墙放行 4000 |

*来源: google/gemma-4-26B-A4B-it 官方模型卡 (config), mlx-dspark README, 本机实测 (M3 Ultra, Aug 2026)。*

---

# Gemma-4-12B Local — 客户端接入指南 (via llmlite)

## 模型信息

| 项 | 值 |
|---|---|
| 模型 ID (llmlite) | `gemma-4-12b-mtp-local` |
| 后端 | 本地 mlx_vlm (:8088) + Google MTP 草稿 (bs=6) |
| 上下文窗口 | **262,144 tokens** |
| max_input_tokens | 229,376 |
| max_output_tokens | 32,768 |
| 能力 | chat / **vision (图片)** / **audio (语音)** / function calling / reasoning / tool choice |
| 成本 | **免费** (本地部署) |

> 官方规格要点: **Unified 多模态**架构 (`Gemma4UnifiedForConditionalGeneration`), Dense 12B, 48 层, 滑动窗口注意力 **1024**, GQA 16/8, 统一视觉编码器 (27 层 ViT) + 统一音频编码器 (**640 维, 640 samples/token**)。文本+图片+音频全模态。

## 连接信息

| 项 | 值 |
|---|---|
| Base URL (本机) | `http://localhost:4000/v1` |
| Base URL (局域网) | `http://192.168.3.231:4000/v1` 或 `http://10.0.0.12:4000/v1` (Thunderbolt) |
| API Key | `sk-redacted` |
| 协议 | OpenAI 兼容 (经 LiteLLM 桥接, Claude Code 的 /v1/messages 也可用) |

> 此 Key 与 muse / 26B 等本地模型共用。

---

## 1. curl 快速测试（文本）

```bash
curl http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LAN_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gemma-4-12b-mtp-local",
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
    model="gemma-4-12b-mtp-local",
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
    model="gemma-4-12b-mtp-local",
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
  model: "gemma-4-12b-mtp-local",
  messages: [{ role: "user", content: "你好" }],
  max_tokens: 200,
});
console.log(resp.choices[0].message.content);
```

---

## Claude Code 接入

```bash
ANTHROPIC_BASE_URL=http://127.0.0.1:4000 \
ANTHROPIC_AUTH_TOKEN=sk-redacted \
ANTHROPIC_MODEL=gemma-4-12b-mtp-local claude
```
或会话内 `/model gemma-4-12b-mtp-local`。工具调用经网关桥接已验证可用（tool_use → get_weather 测试通过）。

> ⚠️ **长会话限制**: 与 26B 相同, 走 mlx_vlm 引擎**无前缀缓存** → 长/恢复纯文本会话请用 `qwen3.8-27b-local`（8084）。
> ⚠️ **pi 客户端不兼容**: 官方实测 Gemma-4-12B 在 pi 的工具协议上不收敛（模型问题, 非服务器）—— 用 Claude Code。

---

## 基准与 A/B 结果（2026-08-21, M3 Ultra, 本机实测）

### MTP vs DSpark（同一 bf16 目标, 4 域, temp=0）

| 指标 | MTP (bs=6, 已关闭) | DSpark (block7, 保留) |
|---|---|---|
| Code | 35.1 t/s | **44.0 t/s** (τ=4.70) |
| Math | 33.5 t/s | **49.1 t/s** (τ=5.29) |
| Agent/JSON | 43.6 t/s | **52.1 t/s** (τ=5.60) |
| Chat | 31.6 t/s | **37.5 t/s** (τ=4.00) |
| **Mean** | 35.9 t/s | **45.6 t/s (1.27×)** |

**结论:** 文本速度 DSpark 胜出（与 26B 相反——MoE 上 MTP 胜, dense 上 DSpark 胜）。但 DSpark 是纯文本路径（丢视觉/音频塔）。当前部署取舍: **:8088 的 MTP 变体提供全模态**（文本+图片+音频）, 速度 ~36-44 t/s; 纯文本高吞吐如需可另起 DSpark :8087。

> ⚠️ **12B 并发限制与 26B 相同**: 已加 `--max-num-seqs 2`（见 26B 部分"已知问题与修复"）。单服务器并发 ≤2；大 transcript 全量 prefill 是主要延迟来源（73K tokens ≈ 2.5-4 分钟 prefill）——**纯文本长会话请用 `qwen3.8-27b-local`（8084）**，12B 适合短会话/多模态单发（视觉负载，客户端 2026-08-28 确认）。

> 📌 **大手册/大图集任务必须分批（2026-08-28 强化）**: 义乌 213 图、行政处罚 169 图等大型打标任务，**按 20-30 图/批**提交，每批独立请求：
> - **失败隔离**: 单批失败只重跑 20-30 图（分钟级），而非整个手册（1-4 小时）
> - **避免超时**: 单请求图片数少 → prefill 短 → 不撞客户端超时窗口（曾实测 284s 请求触发 "will retry in 4m 40s"）
> - **GPU 友好**: 短请求交错执行，不长时间独占 GPU 饿死同机其他模型
> - 注意：分批**不减少**总 prefill 计算量（每图固定 4096 视觉 tokens），只是切小块降低风险

### 部署要点

- 目标: `gemma-4-12B-it-8bit` (**12.7 GB**, 本地从 bf16 转 8-bit, 8.512 bits/weight)
- MTP 草稿: `gemma-4-12B-it-assistant-8bit` (**449 MB**, 本地转换)
- DSpark 草稿 (备用, 纯文本): `dspark_gemma4_12b_block7` (DeepSpec 原生, block7+Markov; 建议 `--max-draft 2 --no-lookup-drafts`, 官方 12B 行实测此配置最优)
- 12B 是 **dense** 模型 → DSpark 接受率好 (τ≈4-5.6); 26B 是 MoE → MTP 更优。选型规律: **dense 用 DSpark, MoE 用 MTP**。

---

## 常见问题

| 问题 | 解决 |
|---|---|
| `401 Unauthorized` | 检查 Authorization 头是否带 `Bearer sk-redacted` |
| `404 model not found` | 确认 model 字段是 `gemma-4-12b-mtp-local`（不是服务器内部路径名） |
| 请求超时 | 长上下文请用 stream；**纯文本长会话请用 qwen3.8-27b-local（8084，前缀缓存）** |
| 图片不识别 | 用 `image_url` + base64 data URI（见上文示例） |
| 局域网连不上 | 确认在 `192.168.3.x` 或 Thunderbolt `10.0.0.x` 网段，防火墙放行 4000 |

*来源: google/gemma-4-12B-it 官方模型卡 (config), mlx-dspark README, 本机实测 (M3 Ultra, Aug 2026)。*

---

> 💡 **本指南未覆盖的内容, 请咨询 agent skill `gemma-dev`。**
