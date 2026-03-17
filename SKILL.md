---
name: ai-news-radar
description: Personalized AI news digests — collects, pre-scores, curates, and delivers daily AI news tailored to your profile. Uses bash+jq pre-filtering for token efficiency.
homepage: https://github.com/CliffYan/ai-news-radar
metadata: { "openclaw": { "emoji": "📡", "requires": { "bins": ["jq"], "anyBins": ["brave-search", "tavily"] }, "install": [{ "id": "jq", "kind": "brew", "formula": "jq", "bins": ["jq"], "label": "Install jq (brew)" }], "files": ["scripts/*", "prompts/*", "config.example.yaml"] } }
---

# AI News Radar

Personalized AI news digests for your OpenClaw agent. Collects AI news from the web, pre-scores with zero LLM tokens, then curates and personalizes using your USER.md profile.

## When to use this skill

- User asks for AI news, AI digest, AI briefing, or tech news summary
- Scheduled via HEARTBEAT.md or cron for daily automated delivery
- User says: "what happened in AI today/this week"

## Pipeline overview

```
COLLECT (search, 0 LLM) → PRE-SCORE (bash+jq, 0 LLM) → CURATE (LLM) → OUTPUT (LLM)
```

**Estimated tokens:** 30K-60K per run (standard depth). Without prescore.sh: 80-150K.

### MANDATORY: Execute every step

**You MUST execute each pipeline step in order. Do NOT skip or combine steps.**

- Step 2 (Collect): You MUST save raw search results as JSON to a temp file.
- Step 3 (Pre-score): You MUST run `prescore.sh` via bash. Do NOT filter/score results yourself.
- Step 4 (Curate): You MUST read the prescore.sh JSON output and work ONLY from that data.
- Step 5 (Output): You MUST include the real `total_input` and `total_output` numbers from prescore.sh.

**If you skip prescore.sh and do filtering yourself, you waste 2-3x more tokens and defeat the purpose of this skill. Never do this.**

---

## STEP 1: Load configuration

Read the config file. Use the first one found:

1. `{baseDir}/config.yaml` (user customized)
2. `{baseDir}/config.example.yaml` (defaults)

Key settings to extract:
- `language` (default: "en")
- `depth` (default: "standard")
- `delivery` (default: direct chat)
- `feishu_webhook` (required if delivery is "feishu")
- `top_stories` (default: 5)
- `max_items` (default: 20)
- `max_search_queries` (default: 8)
- `sources.web_search` (default: true)
- `sources.twitter` (default: false)
- `custom_categories` (default: empty)
- `extra_search_terms` (default: empty)
- `feedback.weekly_checkin` (default: true)
- `prescore_threshold` (default: 3)

Then read `USER.md` for personalization signals (role, industry, interests, technical level, language preference).

**Priority rule: config.yaml > USER.md > built-in defaults.**

If config.yaml sets `language: "zh"` but USER.md implies English, use Chinese.
If neither config nor USER.md exist, use built-in defaults: English, standard depth, 5 base categories, general AI professional perspective.

### Checkpoint: derive dynamic categories NOW

If USER.md exists and has role/industry/interest info, you MUST derive 2-3 dynamic categories RIGHT HERE before proceeding. Write them down explicitly (name + emoji). These will be used in Step 2 (personalized search queries) and Step 4 (classification).

Example: USER.md says "management consultant at Kearney Dubai, exploring AI entrepreneurship" →
- 💼 AI for Consulting & Strategy
- 🏜️ AI in GCC & Middle East
- 🚀 AI Entrepreneurship

**If you skip this step, the entire personalization pipeline fails. Do NOT proceed without defining dynamic categories (when USER.md is available).**

---

## STEP 2: Collect raw news

Read `{baseDir}/prompts/collect.md` for full instructions.

**Summary:** Run **at least 5** web search queries (up to `max_search_queries` from config, default 8) using your search tool. For each result, extract ONLY:
- title
- snippet (first 2 sentences)
- url
- source domain
- published date

**MINIMUM RESULTS: You must collect at least 30 raw items total across all searches.** If you have fewer than 30 after all queries, add more search queries with different keywords until you reach 30. Each search query typically returns 5-10 results, so 5-8 queries should yield 40-80 items.

**CRITICAL: Do NOT read full articles. Titles + 2-sentence snippets only. This is the single biggest token-saving rule.**

Combine all results into a single JSON array and save to a temp file:

```bash
# Create a secure temp file for raw results
RADAR_RAW=$(mktemp /tmp/radar_raw.XXXXXX.json)

cat > "$RADAR_RAW" << 'JSONEOF'
[
  {"title": "...", "snippet": "...", "url": "...", "source": "...", "published": "..."},
  ...
]
JSONEOF
```

**Remember the `$RADAR_RAW` path — you will pass it to prescore.sh in the next step.**

### Checkpoint: verify raw JSON was saved

```bash
jq length "$RADAR_RAW"
```

**Expected: 30 or more.** If you see less than 30, go back and run more search queries from the optional/backup lists in collect.md before proceeding. If this command fails, the JSON is malformed — fix it before proceeding. **Do NOT proceed to Step 3 without a valid JSON file containing at least 30 items.**

### If search tool is not available:

If no search tool is installed (no Brave Search, Tavily, or equivalent):
→ **STOP.** Report to user: "📡 AI News Radar needs a search skill to work. Please install Brave Search (`clawhub install brave-api-search`) or Tavily (`clawhub install tavily-search`)."
→ Do NOT attempt to generate news from memory.

---

## STEP 3: Pre-score (zero LLM tokens)

**You MUST run this bash command. Do NOT skip this step or do the filtering yourself.**

```bash
RADAR_PRESCORED=$(mktemp /tmp/radar_prescored.XXXXXX.json)
bash {baseDir}/scripts/prescore.sh "$RADAR_RAW" --threshold PRESCORE_THRESHOLD > "$RADAR_PRESCORED"
```

Where `PRESCORE_THRESHOLD` is from config (default: 3).

This script does the following WITHOUT using any LLM:
- Filters out non-AI content (keyword matching)
- Scores by source tier (Tier 1: +3, Tier 2: +2, other: +1)
- Adds impact keyword bonus (+2)
- Deduplicates by title similarity
- Adds multi-source bonus (+2 for items appearing in multiple searches)
- Outputs top 15-20 items as JSON

### If prescore.sh fails:

If `jq` is not installed or the script errors:
→ **Fall back to Mode 1**: Send ALL raw search results directly to the curate stage.
→ Warn user in the digest footer: "⚠️ prescore.sh unavailable (jq not installed?). Running in direct mode — higher token usage than normal."
→ Do NOT stop the pipeline.

### Checkpoint: read and verify prescore output

```bash
cat "$RADAR_PRESCORED"
```

**Verify the output contains these fields — if any are missing, prescore.sh did not run correctly:**
- `prescored_at` — timestamp
- `total_input` — number of raw items fed in (should match Step 2 count)
- `total_output` — number of items that passed filtering
- `items` — array of scored items

**You MUST use `total_input` and `total_output` from this JSON in the final digest's pipeline stats. Do NOT make up these numbers.**

### Clean up temp files (after pipeline completes):

```bash
rm -f "$RADAR_RAW" "$RADAR_PRESCORED"
```

---

## STEP 4: Curate (LLM)

Read `{baseDir}/prompts/curate.md` for full instructions.

**Summary:** Process ONLY the pre-scored items (not the raw results). Do the following:

### 4a. Semantic deduplication
Items that describe the same event from different angles → merge into one, list all sources.

### 4b. Score on 5 dimensions (0-14 total)

| Dimension | Max | How to score |
|-----------|-----|-------------|
| Multi-source coverage | 3 | 3+ sources = 3, 2 = 2, 1 = 1 |
| Timeliness | 2 | 24h = 2, 48h = 1, older = 0 |
| Impact | 3 | Major AI company/policy = 3, industry = 2, niche = 1 |
| User relevance | 3 | Matches USER.md = 3, partial = 1, no USER.md = 1 for all |
| Category balance | 3 | Boost underrepresented categories |

### 4c. Classify into taxonomy

**Base categories (always active):**
- 🏗️ AI Infrastructure
- 🧠 LLM & Foundation Models
- 🛠️ AI Applications & Products
- 🛡️ AI Safety, Policy & Regulation
- 💰 AI Ventures & Investments

**Dynamic categories (MANDATORY if USER.md exists):**

If USER.md is present and non-empty, you MUST generate 2-3 dynamic categories BEFORE classification. This is the skill's core personalization feature — skipping it defeats the purpose.

**How to derive dynamic categories from USER.md:**
1. Read USER.md and identify: current role, industry, interests, goals, and geographic focus
2. Generate 2-3 "AI for [X]" categories that match the user's profile. Pick an emoji for each.
3. Write out the categories explicitly before proceeding to classification.

**Example:** If USER.md says the user is a management consultant in the GCC region exploring AI entrepreneurship, generate:
- 💼 AI for Consulting & Strategy
- 🏜️ AI in GCC & Middle East
- 🚀 AI Entrepreneurship

If `custom_categories` exist in config.yaml, use those INSTEAD of auto-generating.

**No USER.md and no custom_categories?** Use only the 5 base categories.

**IMPORTANT: Dynamic categories MUST appear in the final digest.** When classifying items:
1. First check if an item fits a dynamic category. If yes, assign it there — even if it also fits a base category.
2. If a dynamic category has 0 items after classification, actively look for items in base categories that have a secondary fit and reassign them.
3. Each dynamic category should have at least 1 item in the final output. If you truly cannot find any match, note "(no relevant news today)" under that category instead of omitting it silently.

### 4d. Select final items
- Group all items by category (base + dynamic), sorted by score within each category
- Drop anything below score 4/14
- Total items ≤ config `max_items`

### 4e. Deep search (selective)
For the 3-5 highest-scored items overall, run ONE follow-up search each to get more context. This is the only place extra search tokens are spent.

**OUTPUT THIS STAGE AS JSON ONLY.** No prose. Save tokens for the output stage.

---

## STEP 5: Personalize and output

Read `{baseDir}/prompts/personalize.md` for full instructions.

**Summary:** Transform the curated JSON into a human-readable digest.

### Language
Write the ENTIRE digest in the configured language (config.yaml `language`).
Translate headlines naturally — don't produce stiff translated-English structures.

### Depth
- **brief**: 2-3 sentences per story, 1 sentence per category item. ~2-3 min read.
- **standard**: 3-5 sentences per story (what happened + key details + significance). Category items: 1-2 **complete sentences** with at least one specific detail (number, name, or date) — never just a headline fragment. ~5 min read.
- **deep**: full paragraph (5-8 sentences) per story, 2-3 sentences per category item. ~10 min read.

### Personalization
Read USER.md for role, industry, interests, technical level.
- Personalization is **invisible**: it affects story selection, ranking, and dynamic categories — NOT the text of each item
- Adjust jargon level based on technical background
- Do NOT add "why it matters to you" or "和你相关" annotations — just deliver the news
- No USER.md → write for a general AI professional

### Output format

**No "Top Stories" section.** All items are organized purely by category. Within each category, sort by score (highest first). The highest-scored item in each category gets the full depth treatment (3-5 sentences for standard); remaining items get 1-2 sentences.

```
📡 AI News Radar — [Date]

[emoji] [CATEGORY NAME (bold)]
• [Highest-scored item: full summary at configured depth]. [Source Name](url) [Source Name](url)
• [Other items: 1-2 complete sentences with a specific detail]. [Source Name](url)

[emoji] [CATEGORY NAME (bold)]
• ...

[Dynamic category emoji] [DYNAMIC CATEGORY (bold)]
• ...

📬 Sources: N sources across Tier 1-3
📊 Pipeline: X collected → Y pre-scored → Z curated
```

**Formatting rules (CRITICAL):**
- **Category names must be bold** — how this is rendered depends on delivery channel (see Delivery section)
- **Every news item must end with source link(s)** — format depends on delivery channel

Include `📊 Pipeline` stats if config `show_stats` is true (default: true).

**IMPORTANT: The pipeline stats MUST use real numbers from prescore.sh output (`total_input` and `total_output`). Never estimate or fabricate these numbers.**

### Delivery

Send the digest to the configured channel.

#### Feishu (飞书)

**Do NOT use the Feishu message tool.** Send directly via the Feishu webhook API using bash `curl`. This ensures correct rich text rendering with bold and clickable links.

**Prerequisite:** `feishu_webhook` must be set in config.yaml. If not set, fall back to direct chat output and tell the user: "📡 Feishu delivery requires `feishu_webhook` in config.yaml. See config.example.yaml for setup instructions."

**Step 1: Build the JSON payload.** Use Feishu's `post` message type with rich text structure. Save it to a temp file:

```bash
RADAR_MSG=$(mktemp /tmp/radar_msg.XXXXXX.json)
cat > "$RADAR_MSG" << 'JSONEOF'
{
  "msg_type": "post",
  "content": {
    "post": {
      "zh_cn": {
        "title": "📡 AI News Radar — 2026.03.09",
        "content": [
          [
            {"tag": "text", "text": "🏗️ ", "style": []},
            {"tag": "text", "text": "AI 基础设施", "style": ["bold"]}
          ],
          [
            {"tag": "text", "text": "• 数据中心电力需求持续飙升，Goldman Sachs 预测 2026 年电价上涨 6%。 "},
            {"tag": "a", "text": "CNBC", "href": "https://cnbc.com/article"},
            {"tag": "text", "text": " "},
            {"tag": "a", "text": "NYT", "href": "https://nytimes.com/article"}
          ],
          [
            {"tag": "text", "text": "• Trump 召集科技巨头签署协议，确保新增电力成本由企业承担。 "},
            {"tag": "a", "text": "White House", "href": "https://whitehouse.gov/article"}
          ],
          [
            {"tag": "text", "text": " "}
          ],
          [
            {"tag": "text", "text": "🧠 ", "style": []},
            {"tag": "text", "text": "LLM 与基础模型", "style": ["bold"]}
          ],
          [
            {"tag": "text", "text": "• DeepSeek V4 发布，参数量达万亿级。 "},
            {"tag": "a", "text": "AI2Work", "href": "https://ai2work.com/article"}
          ]
        ]
      }
    }
  }
}
JSONEOF
```

**Feishu rich text structure rules:**
- Top level: `msg_type: "post"`, content nested under `content.post.zh_cn` (use `en_us` if language is English)
- `title`: the digest header (e.g. `📡 AI News Radar — [Date]`)
- `content`: array of paragraphs, where **each inner array `[...]` is one line**
- Category header line: `[{"tag": "text", "text": "🏗️ "}, {"tag": "text", "text": "分类名", "style": ["bold"]}]`
- News item line: `[{"tag": "text", "text": "• 新闻内容。 "}, {"tag": "a", "text": "Source", "href": "https://..."}]`
- Blank line between categories: `[{"tag": "text", "text": " "}]`
- Multiple sources: add multiple `{"tag": "a", ...}` elements separated by `{"tag": "text", "text": " "}`

**Step 2: Send via curl.**

```bash
curl -s -X POST "FEISHU_WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d @"$RADAR_MSG"
rm -f "$RADAR_MSG"
```

Replace `FEISHU_WEBHOOK_URL` with the actual URL from config.yaml `feishu_webhook`.

**Step 3: Verify.** If curl returns `{"code":0}`, delivery succeeded. If it fails, output the digest as direct chat message instead.

#### Telegram
Use HTML: `<b>bold</b>` and bare URLs (Telegram auto-links)

#### Email
Use HTML: `<b>bold</b>` and `<a href="url">Source Name</a>`

#### Direct chat (fallback)
Use markdown: `**bold**` and `[Source Name](url)`

If delivery channel is not configured or fails → output as direct chat message.

---

## STEP 6: Weekly feedback (if enabled)

If config `feedback.weekly_checkin` is true AND today is `feedback.checkin_day` (default: Monday):

After delivering the digest, ask the user:

> "📡 AI News Radar weekly check-in: This week I covered [list categories with item counts]. Which topics do you want more or less of? Any areas I'm missing?"

When the user responds:
1. Parse their preferences (e.g., "more robotics, less policy")
2. Update `config.yaml` → `extra_search_terms` and scoring weights accordingly
3. Confirm the update to the user

---

## Error handling

| Situation | Action |
|-----------|--------|
| No search skill installed | STOP. Tell user to install Brave Search or Tavily. |
| Search returns 0 results for a query | Skip that query, continue others. |
| All searches return 0 | Send: "📡 Unable to fetch AI news today. Please check your search tool." |
| jq not installed / prescore.sh fails | Fall back to Mode 1 (direct LLM). Warn about higher token usage. |
| A category has 0 items | Omit that category section silently. |
| USER.md missing or empty | Use 5 base categories, English, standard depth. No dynamic categories. |
| config.yaml missing | Use config.example.yaml. |
| Both config and USER.md missing | Use built-in defaults (see Step 1). |
| Delivery channel fails | Output digest as direct chat message. |
| LLM output malformed | Retry once. If still fails, deliver partial digest with available content. |

**Core principle: Never fully break. Degrade gracefully. Deliver something useful.**

---

## File reference

| File | Purpose |
|------|---------|
| `{baseDir}/scripts/prescore.sh` | Zero-LLM pre-scoring (bash + jq) |
| `{baseDir}/prompts/collect.md` | Stage 2: search strategy details |
| `{baseDir}/prompts/curate.md` | Stage 4: scoring and classification details |
| `{baseDir}/prompts/personalize.md` | Stage 5: output formatting details |
| `{baseDir}/config.yaml` | User configuration (if exists) |
| `{baseDir}/config.example.yaml` | Default configuration |

## Security

- This skill performs web searches, runs a local bash script (prescore.sh), and optionally sends messages via Feishu webhook.
- The Feishu webhook URL is stored in config.yaml (gitignored) and only used to POST the digest to your configured group chat.
- prescore.sh reads from stdin/file and writes to stdout. No network calls.
- No API keys required beyond your existing search skill (plus Feishu webhook URL if using Feishu delivery).

```
# SECURITY MANIFEST
# Environment variables accessed: PRESCORE_THRESHOLD, PRESCORE_MAX_OUTPUT (optional)
# External endpoints called: Feishu webhook (open.feishu.cn, only if delivery=feishu)
# Local files read: config.yaml, config.example.yaml, USER.md, prescore.sh, prompts/*.md
# Local files written: /tmp/radar_raw.XXXXXX.json, /tmp/radar_prescored.XXXXXX.json, /tmp/radar_msg.XXXXXX.json (mktemp, auto-cleaned)
```
