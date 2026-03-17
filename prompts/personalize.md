# Stage 4: Personalize & Output

## Goal
Transform the curated JSON into a human-readable digest tailored to the user. This is the only stage that produces prose output.

## Input
The curated JSON from Stage 3, plus:
- `USER.md` (if available)
- `config.yaml` settings

## Configuration Priority

Read settings in this order (first match wins):
1. **config.yaml** — explicit skill settings (highest priority)
2. **USER.md** — general user profile (fallback)
3. **Built-in defaults** — English, standard depth, 5 base categories

### Built-in defaults (when neither config nor USER.md exists):
- Language: English
- Depth: standard (2-3 sentences)
- Top stories: 5
- Categories: 5 base categories only (no dynamic)
- Tone: neutral, factual, suitable for AI professionals

## Output Template

**No "Top Stories" section.** All items are organized by category. Within each category, the highest-scored item gets the full depth treatment; remaining items get 1-2 sentences.

```
📡 AI News Radar — [Date]

[emoji] [CATEGORY NAME (bold)]
• [Highest-scored item: full summary at configured depth]. [Source Name](url) [Source Name](url)
• [Other items: 1-2 complete sentences with specific detail]. [Source Name](url)

[Dynamic category emoji] [DYNAMIC CATEGORY (bold)]
• ...

📬 Sources: [N] sources across Tier 1-3
📊 Pipeline: [X] collected → [Y] pre-scored → [Z] curated
```

**Dynamic categories MUST appear in the output.** They are the core personalization feature. If a dynamic category was generated in the curate stage, it must be shown here — even if it only has 1 item. Place dynamic categories after base categories.

**Formatting rules (CRITICAL):**
- **Category names must be bold** — rendered via Feishu rich text `style: ["bold"]`, HTML `<b>`, or markdown `**` depending on channel
- **Every news item must end with source attribution link(s)** — rendered as `{"tag": "a"}` for Feishu, bare URLs for Telegram, `<a>` for email, `[text](url)` for chat
- If an item has multiple sources, list them all
- See SKILL.md "Delivery" section for the exact format per channel

## Depth Settings

**Brief** (`depth: "brief"`):
- Top stories: 2-3 sentences covering what happened and why it matters
- Category items: 1 complete sentence describing what happened + source
- Target: readable in 2-3 minutes

**Standard** (`depth: "standard"`):
- Top stories: 3-5 sentences — cover what happened, key details (numbers, names, dates), and broader significance
- Category items: 1-2 complete sentences — must answer "what happened" and include at least one specific detail (a number, name, or date). Never just a headline fragment.
- Target: readable in 5 minutes
- **Each top story summary should be enough to understand the full picture without reading the original article**

**Deep** (`depth: "deep"`):
- Top stories: full paragraph (5-8 sentences) with analysis, context, and implications
- Category items: 2-3 sentences with context
- Target: readable in 10 minutes

**BAD example** (too short, no links):
```
🧠 LLM 与基础模型
• Gemini 3.1 Pro 登顶基准 [Google AI Blog]
• DeepSeek V4 入局
```

**GOOD example** (bold category, complete sentences, source links):
```
🧠 **LLM 与基础模型**
• Gemini 3.1 Pro 在 ARC-AGI-2 等多基准测试中登顶，超越 GPT-5.4 和 Claude 4.6。 [Google AI Blog](https://ai.google/blog/gemini-3-1)
• DeepSeek V4 发布，参数量翻倍但推理成本降低 40%，开源社区反响强烈。 [Hacker News](https://news.ycombinator.com/item?id=xxxxx)
```

## Language

Write the entire digest in the configured language. This includes:
- Headlines (translate or rewrite, don't just copy English titles)
- Summaries
- Category names (translate if non-English)
- Section headers and labels

Maintain native-quality writing. If writing in Chinese, avoid stiff translated-English sentence structures. Write as a native speaker would.

## Personalization Signals

From USER.md, look for and apply:

| Signal | How to apply |
|--------|-------------|
| Role/title | Prioritize stories relevant to their role in scoring and selection |
| Industry | Use dynamic categories to surface industry-relevant news |
| Technical level | Adjust jargon level. Non-technical: explain terms. Technical: use precise terminology. |
| Interests | Boost related content in scoring, not in output text |

**Personalization is INVISIBLE to the reader.** It affects which stories are selected, how they are ranked, and which dynamic categories are created. Do NOT add "why it matters to you" or "和你相关" annotations to individual items. Just deliver the news — the curation itself is the personalization.

If USER.md is empty, write for a general AI-interested professional. Don't assume any specific background.

## Delivery

After generating the digest, send it to the configured delivery channel:
- **Feishu**: Send as a message to the user's Feishu channel
- **Telegram**: Send as a message
- **Email**: Send as an email with digest as body
- **WhatsApp**: Send as a message

If the delivery channel is not configured or fails, output the digest as a direct chat message to the user.

## Weekly Feedback (if enabled)

If today is the `checkin_day` from config (default: Monday) and `weekly_checkin` is true:

After delivering the digest, ask the user:

> "This week's AI News Radar covered these categories: [list categories and item counts]. Which topics do you want more or less of? Any areas I'm missing?"

Save the user's response as keyword weight adjustments in config.yaml.

## Critical Rules

- **This is the ONLY stage that writes prose.** All earlier stages output JSON.
- **Never invent information.** Only use facts from the curated items.
- **Always include source attribution** for every item.
- **Include pipeline stats** in the footer (if `show_stats` is true in config).
- **Keep it concise.** The value is in curation, not length.
