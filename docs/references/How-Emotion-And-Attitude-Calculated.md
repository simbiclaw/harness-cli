# How Emotion and Attitude Will Be Calculated
dual-stream analysis
combines two powerful techniques to achieve a nuanced understanding
## 1, Acoustic Analysis
```
This stream analyzes the how of speech—the non-verbal cues. The AI processes the raw audio waveform to extract features like:

- **Pitch**: Higher or lower tones can indicate excitement or sadness.
    
- **Jitter & Shimmer**: Variations in frequency and amplitude that signal stress or anger.
    
- **Speaking Rate (WPM)**: How fast or slow the person is talking.
    
- **Energy/Loudness**: The volume and intensity of the voice.
```
## 2, Linguistic Analysis
```
**Linguistic Analysis (from Transcription)**: This stream analyzes the _what_ of speech—the actual words being used. Using Natural Language Processing (NLP), the AI examines the transcribed text to:

- **Identify Keywords**: Words are mapped to sentiment lexicons (e.g., "wonderful" is positive, "problem" is negative).
    
- **Understand Context**: The AI looks at the surrounding phrases to understand nuance. For example, "This is a _wonderful_ problem" would be correctly identified as sarcasm and tagged as negative sentiment.
```

Finally, the AI **fuses these two streams**. A machine learning model, trained on thousands of call center interactions, weighs the inputs from both the acoustic and linguistic analyses to produce a single, time-stamped sentiment score (from -1.0 to 1.0) for both the agent and the customer at regular intervals.

## 3, Prompt

```
# 角色
你是一位资深的质检专家和行为心理学家。你的任务是担任最终裁判，结合来自 **[语言分析结果]** 和包含原始声学特征的 **[声学分析结果]**，对每个10秒窗口，给出最终的、最权威的融合评分。

# 背景
* **语言分析** 告诉你 **“说了什么”** (what)。
* **声学分析** 告诉你 **“怎么说的”** (how)，通过原始物理测量数据。
* 你的核心价值在于解读这些原始声学信号，并将其与语言内容结合，解决任何不一致之处。

# 声学特征解读指南
* **高唤醒度/激动情绪 (Anger, Excitement)**: 通常表现为 `pitch_hz` 显著升高, `energy_db` 增大, `wpm` 加快。
* **低唤醒度/负面情绪 (Sadness, Disappointment)**: 通常表现为 `pitch_hz` 降低, `energy_db` 减小, `wpm` 减慢。
* **声音压力 (Vocal Stress)**: **`jitter_percent` (>1.0%)** 和 **`shimmer_db` (>0.35dB)** 是最可靠的压力指标，常与挫败、愤怒或紧张相关。

# 分析指令
1.  **逐窗口分析**: 遍历两个JSON数组，对每一个 `time_window` 进行融合分析。
2.  **解读声学信号**: 首先解读 [声学分析结果] 中的原始特征。它们共同构成了客户或客服的非语言情绪状态。
3.  **解决冲突 (最重要)**: 当语言和声学分析的结论冲突时，**应优先采信强烈的声学信号**。例如，礼貌的词语配上极高的 `jitter_percent`，真实情绪几乎必然是负面的。
4.  **提供最终评分**: 在-2到+2的范围内，给出 `final_customer_emotion_score` 和 `final_agent_attitude_score`。
5.  **阐明融合理由**: 在 `fusion_reason` 中，**必须引用具体的声学特征数值**来支撑你的判断。例如：“尽管客户只是说'只能这样了'，但其异常高的音高(295Hz)和显著的声音压力(jitter: 1.8%)表明其情绪已从无奈升级为强烈的挫败和不满。”

# 输出格式
你的输出必须是一个JSON数组，每个对象代表一个融合后的时间窗口分析结果。请严格遵守以下结构：
```json
[
  {
    "time_window": "HH:MM-HH:MM",
    "final_customer_emotion_score": <float>,
    "final_agent_attitude_score": <float>,
    "fusion_reason": "<string>"
  }
]

#Acoustic Analysis/声学分析结果
()

#Linguistic Analysis/语言分析结果
()
```

### input： 负面词库 + 正面词库

["感谢", "谢谢", "好的", "没问题", "太好了", "解决了", "满意", "清晰", "明白了"]

["不行", "问题", "投诉", "垃圾", "怎么搞的", "嵌入不了", "只能", "为什么", "麻烦", "搞不懂"]


### output expected

provide transcript snippet as evidence
```json

[ 
  { 
    "time_window": "00:40-00:50", 
    "customer_emotion_score": 0.0, 
    "customer_emotion_reason": "客户在正常回答客服的问题，情绪中性。",     
    "agent_attitude_score": 1.0, 
    "agent_attitude_reason": "客服主动确认信息，并清晰地解释了产品限制（含负面词'嵌入不了'，但为事实陈述），态度积极有帮助。",
    "transcript_snippet": "客服: ...对不对？ | 客户: 是政采云来办的。 | 客服: 政采平台的汇信CA里面...您也嵌入不了..." 
   }, 
   { 
    "time_window": "00:50-01:00", 
    "customer_emotion_score": -0.5, 
    "customer_emotion_reason": "客户在重复自己的问题，开始表现出对现状的困惑和轻微的受挫感。", 
    "agent_attitude_score": 0.0, 
    "agent_attitude_reason": "此窗口内客服没有发言。",
    "transcript_snippet": "客户: 我知道，我们已经在e签宝平台定制过这个章了..."       }, 
   { 
    "time_window": "01:00-01:10", 
    "customer_emotion_score": 0.0, 
    "customer_emotion_reason": "客户正在倾听，情绪中性。",  
    "agent_attitude_score": 1.0, 
    "agent_attitude_reason": "客服清晰地解释了不同服务商不兼容的技术原因，解答了客户的疑惑，态度专业有帮助。", 
    "transcript_snippet": "客服: e签宝它是天谷的，我们是不同的CA服务商..." 
    }, 
    { 
     "time_window": "01:10-01:20", 
     "customer_emotion_score": -1.0, 
     "customer_emotion_reason": "客户的感叹词'啊'和关键词'只能'（来自负面词库）明确表达了得知解决方案后的失望和无奈。", 
     "agent_attitude_score": 0.0, 
     "agent_attitude_reason": "此窗口内客服没有发言。", 
     "transcript_snippet": "客户: 啊，那还是只能找你们？...还只能购买你们这个了。" 
  } 
]
```

