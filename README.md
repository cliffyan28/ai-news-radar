# 📡 AI News Radar

**Personalized AI news digests for OpenClaw agents — your agent reads the internet so you don't have to.**

> Think of it as a "Toutiao / ByteDance-style" personalized news feed, but powered by your own AI agent instead of opaque algorithms. Your agent knows you, curates for you, and delivers to your preferred channel.

[![ClawHub](https://img.shields.io/badge/ClawHub-ai--news--radar-blue)](https://clawhub.com/skills/ai-news-radar)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## Why AI News Radar?

The AI industry moves fast. Hundreds of articles, papers, product launches, and policy updates hit the wire every day. Existing solutions force you to either:

- **Subscribe to 10+ newsletters** and spend 30 min skimming duplicates
- **Scroll Twitter/X** hoping the algorithm surfaces what matters to you
- **Use generic AI summaries** that don't know your role, interests, or expertise level

AI News Radar takes a different approach: **your OpenClaw agent already knows who you are** (via `USER.md`). This skill teaches it to collect, filter, classify, and deliver AI news tailored to *you* — in your language, at your depth level, on your schedule.

---

## How It Works

```
┌──────────────────────────────────────────────────────────┐
│                     AI News Radar                        │
│                                                          │
│  ┌──────────┐  ┌──────────────┐  ┌────────┐  ┌───────┐  │
│  │ COLLECT   │→│ PRE-SCORE    │→│ CURATE  │→│ OUTPUT │  │
│  │ (Agent)   │  │ (bash+jq)   │  │ (LLM)  │  │ (LLM) │  │
│  │           │  │             │  │         │  │        │  │
│  │ Web search│  │ Keyword     │  │ Dedup   │  │USER.md │  │
│  │ 50-80 raw │  │ filter      │  │ Score   │  │Language│  │
│  │ results   │  │ Source tier  │  │ Classify│  │Depth   │  │
│  │           │  │ Dedup       │  │ Rank    │  │Format  │  │
│  │           │  │ → 15-20 top │  │ → 10-15 │  │        │  │
│  └──────────┘  └──────────────┘  └────────┘  └───────┘  │
│       0 LLM         0 LLM        ~15K tok    ~15K tok   │
│                                                          │
│                          Total: ~30K-60K tokens/day      │
└──────────────────────────────────────────────────────────┘
```

**Four-stage pipeline, two-mode processing:**

1. **Collect** (Agent, no LLM reasoning) — Agent uses its search tool (Brave Search, Tavily, etc.) to gather raw results across multiple AI-related queries. Outputs raw JSON.

2. **Pre-Score** (bash + jq, zero LLM tokens) — `prescore.sh` filters and scores results using keyword matching, source-tier weighting, and title-based deduplication. Reduces 50-80 raw items to 15-20 candidates. **This is where the token savings happen.**

3. **Curate** (LLM) — Agent processes only the pre-scored candidates. Performs semantic deduplication, multi-dimensional scoring, classification into taxonomy, and selects top 10-15 stories.

4. **Personalize & Output** (LLM) — Reads `USER.md` to understand the user's role, industry, and interests. Adjusts priority, depth, and language. Formats and delivers the digest.

---

## Classification Taxonomy

### Base Categories (always present)

| # | Category | What It Covers |
|---|----------|---------------|
| 🏗️ | **AI Infrastructure** | Chips, cloud platforms, MLOps, training frameworks, deployment tools |
| 🧠 | **LLM & Foundation Models** | New model releases, benchmarks, architecture breakthroughs, open-source models |
| 🛠️ | **AI Applications & Products** | Product launches, feature updates, real-world use cases, demos |
| 🛡️ | **AI Safety, Policy & Regulation** | Government actions, alignment research, safety frameworks, legal developments |
| 💰 | **AI Ventures & Investments** | Funding rounds, acquisitions, partnerships, market moves, IPOs |

### Dynamic Industry Categories (auto-generated from USER.md)

If your `USER.md` mentions your industry or interests, the agent automatically generates 2-3 additional categories. Examples:

| USER.md says | Auto-generated category |
|-------------|------------------------|
| "I work in media/publishing" | 📺 **AI for Media** |
| "Interested in finance" | 💹 **AI for Finance** |
| "Energy sector consultant" | ⚡ **AI for Energy** |
| "Healthcare researcher" | 🏥 **AI for Healthcare** |

You can also manually define custom categories in `config.yaml` to override or supplement the auto-generated ones.

**No USER.md?** No problem — the skill defaults to the 5 base categories with a balanced, general AI professional perspective.

---

## Scoring & Deduplication

### Pre-Score (prescore.sh, zero LLM tokens)

Before any LLM processing, the bash script applies three filters:

- **Keyword gate**: Title/snippet must contain AI-related terms. Non-AI results are discarded.
- **Source tier bonus**: Results from Tier 1 sources (company blogs, top tech media) get +3 points. Tier 2 (community signals like HN) get +2. Others get +1.
- **Title dedup**: Items with high title overlap are merged, keeping the highest-scoring version.

### LLM Curation Score (5 dimensions, 0-14 scale)

| Dimension | Points | Logic |
|-----------|--------|-------|
| Multi-source coverage | 0-3 | 3+ independent sources = 3, 2 sources = 2, 1 source = 1 |
| Timeliness | 0-2 | Within 24h = 2, within 48h = 1, older = 0 |
| Impact | 0-3 | Major AI company or policy = 3, industry-level = 2, niche = 1 |
| User relevance | 0-3 | Matches USER.md industry/interest = 3, partial match = 1, none = 0 |
| Category balance | 0-3 | Boosts underrepresented categories to ensure diversity |

Items scoring below threshold are dropped. Top 10-15 proceed to final output.

---

## Information Sources

All sources are reached **indirectly via web search** — no API keys or RSS feeds required. The agent uses structured search queries designed to surface content from:

**Tier 1 — Primary Sources (highest weight)**
- Company blogs: OpenAI, Anthropic, Google AI/DeepMind, Meta AI, NVIDIA, Microsoft AI, Apple ML
- Top tech media: MIT Technology Review, The Verge, TechCrunch, Ars Technica, Wired, 404 Media

**Tier 2 — Community Signals (importance validation)**
- Hacker News AI discussions, Reddit r/MachineLearning, r/LocalLLaMA, HuggingFace trending papers

**Tier 3 — Industry Depth**
- Import AI (Jack Clark), Latent Space, AI Snake Oil (Arvind Narayanan), One Useful Thing (Ethan Mollick), Simon Willison's Weblog, Interconnects (Nathan Lambert)

**Tier 4 — Expansion (V1.1+, requires additional skills)**
- Twitter/X (requires `x-twitter` skill)

The skill does not hardcode specific URLs. Instead, it provides the agent with **search strategies** — keyword combinations and time filters — that naturally surface content from these sources.

---

## Quick Start

### Install

```bash
clawhub install ai-news-radar
```

### Prerequisites

- **Required**: A search skill (Brave Search, Tavily, or equivalent)
- **Required**: `jq` installed on host (`apt install jq` or `brew install jq`)
- **Optional**: `x-twitter` skill for Twitter/X coverage

### Configure

```bash
cp ~/.openclaw/skills/ai-news-radar/config.example.yaml \
   ~/.openclaw/skills/ai-news-radar/config.yaml
```

### Automate

Add to your `HEARTBEAT.md` or cron:

```markdown
## Daily AI Digest
Every day at 9:00 AM:
1. Read the ai-news-radar SKILL.md
2. Follow the collect → prescore → curate → output pipeline
3. Deliver the digest to my configured channel
```

### Run Manually

> "Give me today's AI news digest"

---

## Configuration

### config.yaml vs USER.md

| What | Where | Priority |
|------|-------|----------|
| Your identity (role, industry, interests) | USER.md | Fallback |
| Skill-specific overrides (language, depth, categories) | config.yaml | **Highest** |
| Neither configured | Built-in defaults | Lowest |

**Rule: config.yaml > USER.md > built-in defaults.**

### Key Settings

```yaml
language: "en"          # "en", "zh", "es", "ja", "ko", etc.
delivery: "feishu"      # "feishu", "telegram", "email", "whatsapp"
depth: "standard"       # "brief", "standard", "deep"
top_stories: 5
max_items: 20

sources:
  web_search: true
  twitter: false        # Requires x-twitter skill

custom_categories:
  - name: "AI for Finance"
    emoji: "💹"
    keywords: ["quant trading", "robo-advisor", "fintech AI"]

feedback:
  weekly_checkin: true   # Agent asks weekly preference questions
```

See [`config.example.yaml`](config.example.yaml) for all options.

---

## Personalization

### Static (from USER.md)

| Signal | Effect |
|--------|--------|
| **Role** (e.g., "Strategy Consultant") | Prioritizes business & investment stories |
| **Industry** (e.g., "Energy sector") | Auto-generates "AI for Energy" category |
| **Technical level** | Adjusts jargon and explanation depth |
| **Interests** (e.g., "Robotics") | Boosts related content in scoring |
| **Language preference** | Outputs in preferred language |

### Adaptive (weekly feedback loop)

Every week, the agent asks:

> "Here's what I sent you this week. Which categories or topics do you want more or less of?"

Feedback is saved to `config.yaml` keyword weights, improving future digests automatically.

---

## Example Output

```
📡 AI News Radar — March 7, 2026

🔥 TOP STORIES

1. OpenAI launches GPT-5 with native multimodal reasoning
   OpenAI announced GPT-5 with integrated vision, audio, and code
   execution. Early benchmarks show 40% improvement on complex
   reasoning over GPT-4.5. API access immediate, ChatGPT next week.
   [Sources: OpenAI Blog, TechCrunch, The Verge, Hacker News]
   Score: 13/14

2. EU AI Act enforcement begins for high-risk systems
   Companies in healthcare, finance, and critical infrastructure
   now face active compliance deadlines. First audits expected Q2.
   Penalties up to €35M or 7% of global revenue.
   [Sources: Ars Technica, MIT Tech Review]
   Score: 11/14

3. Figure AI closes $1.5B Series C at $15B valuation
   Largest-ever humanoid robotics funding round. Led by Microsoft
   and NVIDIA. Funds toward manufacturing and deployment with
   BMW and Amazon.
   [Sources: TechCrunch, The Information, Hacker News]
   Score: 10/14

🏗️ AI INFRASTRUCTURE
• NVIDIA announces Blackwell Ultra B300 with 30% memory bandwidth
  improvement, shipping Q3 2026. [NVIDIA Blog]
• Google TPU v6 benchmarks leak showing competitive H100
  performance at lower cost. [Hacker News]

🧠 LLM & FOUNDATION MODELS
• Meta releases LLaMA 4 Scout, first open-source MoE with
  109B active parameters. [Meta AI, Reddit]
• Mistral open-sources Codestral 2 with 256K context. [The Verge]

🛠️ AI APPLICATIONS & PRODUCTS
• Cursor launches multi-file AI editing with background agents.
  [Hacker News, Ars Technica]

🛡️ AI SAFETY, POLICY & REGULATION
• Anthropic publishes updated Responsible Scaling Policy with new
  evaluation thresholds. [Anthropic Blog]

💰 AI VENTURES & INVESTMENTS
• Perplexity AI in talks for $1B round at $12B valuation.
  [The Information]

⚡ AI FOR ENERGY (personalized)
• DeepMind partners with Ørsted for AI-optimized offshore wind
  operations. [MIT Tech Review]

📬 Sources: 11 sources across Tier 1-3
📊 Pipeline: 72 collected → 18 pre-scored → 14 curated
```

---

## Error Handling & Fallback

The pipeline degrades gracefully — it never fully breaks:

| Failure | Behavior |
|---------|----------|
| Search tool missing | Reports error, suggests installing Brave Search or Tavily |
| Search returns 0 for a query | Skips that query, continues with others |
| `jq` not installed / prescore.sh fails | Falls back to mode 1 (all results → LLM). Warns about higher token cost |
| A category has no results | Omits that section silently |
| USER.md empty or missing | Uses 5 base categories, English, standard depth |
| All sources fail | Sends: "Unable to fetch AI news. Please check search tool config." |

**Fallback priority (token-efficient first):**
1. Web search → prescore.sh → LLM curate (~30-60K tokens)
2. Web search → LLM direct (~80-150K tokens, if prescore fails)
3. Twitter only (if web search down, requires x-twitter)
4. Error message (all sources fail)

---

## Token Efficiency

| Depth | Tokens/day | Approx. cost (Sonnet-tier) |
|-------|-----------|---------------------------|
| Brief | 25K-40K | ~$0.08-0.12 |
| Standard | 35K-60K | ~$0.10-0.18 |
| Deep | 50K-80K | ~$0.15-0.24 |

**How we keep tokens low:**
- `prescore.sh` filters before LLM sees anything (biggest savings)
- Agent collects titles + 2 sentences only, never full articles
- Curation stage outputs JSON scores, not prose
- Only top 3-5 stories get follow-up deep search
- Recommend cheaper models (MiniMax, Haiku) for daily runs

---

## Known Limitations

- **English-source bias**: Information comes via web search, which skews English. Major Chinese AI events (DeepSeek, ByteDance) are covered when English media reports them, but purely domestic news may be missed.
- **Search engine dependency**: Quality depends on your search tool's coverage and freshness.
- **No real-time tracking**: Each digest is a point-in-time snapshot. Corrections to earlier stories are not retroactively tracked.
- **Heuristic pre-scoring**: `prescore.sh` uses keyword matching, not semantic understanding. Important stories with unconventional titles may be scored low.
- **No video/audio**: Cannot process YouTube, podcasts, or video content yet (roadmap V2.1).
- **Stateless per run**: Doesn't remember yesterday's digest. May occasionally repeat stories across days (roadmap V1.3).

---

## Roadmap

- [x] **V1.0** — prescore.sh + LLM curation + 5 base + dynamic categories + weekly feedback
- [ ] **V1.1** — Twitter/X integration (`x-twitter` skill)
- [ ] **V1.2** — RSS feed support via optional script
- [ ] **V1.3** — History awareness (cross-day dedup)
- [ ] **V1.4** — Weekly trend report ("What shifted this week")
- [ ] **V2.0** — Cross-user trending (shared signals)
- [ ] **V2.1** — Video/audio content (YouTube transcripts)
- [ ] **V2.2** — Multi-language source mixing (EN + ZH → user language)

---

## Project Structure

```
ai-news-radar/
├── SKILL.md                # Main skill file (ClawHub entry point)
├── scripts/
│   └── prescore.sh         # Zero-LLM pre-scoring (bash + jq)
├── prompts/
│   ├── collect.md          # Search strategy instructions
│   ├── curate.md           # LLM scoring, dedup, classification
│   └── personalize.md      # USER.md-aware output formatting
├── config.example.yaml     # Configuration template
├── README.md
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE                  # MIT
```

---

## Inspiration

Inspired by [AI News Digest](https://ai-digest.liziran.com) by Nate Lee (李自然), whose methodology of algorithmic scoring + AI writing + human rule-tuning proved that high-quality AI curation works without manual editorial intervention.

AI News Radar brings this philosophy into the agent ecosystem: instead of one centralized website, every user gets their own personalized curator.

---

## License

MIT — use it, fork it, make it yours.
