# Stage 3: Curate

## Goal
Take the pre-scored results from prescore.sh and perform semantic deduplication, multi-dimensional scoring, and classification. Output a structured ranked list.

## Input
You receive the JSON output from prescore.sh. These items have already passed keyword filtering and basic scoring. Typically 15-20 items.

## Step 1: Semantic Deduplication

prescore.sh did title-based dedup. You now do **semantic dedup**:
- If two items describe the same underlying event from different angles, merge them.
- Keep the version with the most information. Note the other source(s) as additional coverage.
- Example: "OpenAI releases GPT-5" and "GPT-5 benchmark results show 40% improvement" → merge into one story, note both sources.

## Step 2: Multi-Dimensional Scoring

Score each remaining item on 5 dimensions. Output as JSON.

```json
{
  "title": "...",
  "sources": ["openai.com", "techcrunch.com"],
  "scores": {
    "multi_source": 2,      // 0-3: how many independent sources cover this
    "timeliness": 2,         // 0-2: published within 24h=2, 48h=1, older=0
    "impact": 3,             // 0-3: major company/policy=3, industry=2, niche=1
    "user_relevance": 2,     // 0-3: matches USER.md interests=3, partial=1, none=0
    "category_balance": 1,   // 0-3: boost if this category is underrepresented
    "total": 10              // sum of above
  },
  "category": "LLM & Foundation Models"
}
```

### Scoring guidelines:

**Multi-source coverage** — This is the strongest importance signal (per AI News Digest methodology). If only one source mentions it, it might just be important to that source. If 3+ sources independently cover it, it's genuinely significant.

**User relevance** — Read USER.md. If the user works in energy and a story is about AI for grid optimization, score 3. If the user is a strategy consultant and the story is about AI business moves, score 3. No USER.md = score 1 for everything (neutral).

**Category balance** — After initial scoring, check: are all top items in the same category? If yes, boost items from underrepresented categories by +1-2 to ensure diversity. The digest should cover at least 3 different categories.

## Step 3: Classification

Assign each item to exactly one category:

**Base categories (always available):**
- 🏗️ AI Infrastructure
- 🧠 LLM & Foundation Models
- 🛠️ AI Applications & Products
- 🛡️ AI Safety, Policy & Regulation
- 💰 AI Ventures & Investments

**Dynamic categories (MANDATORY if USER.md exists — do NOT skip):**

Before classifying any items, you MUST first derive 2-3 dynamic categories from USER.md:

1. Read USER.md → identify: role, industry, interests, goals, geographic focus
2. Generate 2-3 "AI for [X]" categories. Pick an emoji for each.
3. **Write out the dynamic categories explicitly as part of your JSON output** before classifying items into them.

Example derivation:
- USER.md says: management consultant, GCC region, AI entrepreneurship →
  - 💼 AI for Consulting & Strategy
  - 🏜️ AI in GCC & Middle East
  - 🚀 AI Entrepreneurship
- USER.md says: data scientist, healthcare, drug discovery →
  - 🏥 AI for Healthcare
  - 🔬 AI for Drug Discovery

If config.yaml has `custom_categories`, use those instead of auto-generating.
If USER.md is empty or missing, skip dynamic categories entirely.

**Classification priority: check dynamic categories FIRST.** For each item, ask: "Does this relate to the user's industry/interests?" If yes, assign to the matching dynamic category. Only fall back to base categories if there is no dynamic category fit.

**If a dynamic category has 0 items**, look for items assigned to base categories that have a secondary connection to the user's interests and reassign them. Each dynamic category should have at least 1 item.

## Step 4: Select and Rank

**No "Top Stories" section.** All items are organized by category.

1. Group all items by their assigned category (base + dynamic).
2. Within each category, sort by total score (descending).
3. **Ensure dynamic categories are represented.** Items in dynamic categories count toward `max_items` but should not be cut in favor of base category items.
4. Total items should not exceed config `max_items` (default 20).
5. Drop items scoring below 4/14.

## Output Format

Output the final ranked list as JSON. This will be passed to the personalize stage.

```json
{
  "date": "2026-03-07",
  "pipeline_stats": {
    "collected": 72,
    "prescored": 18,
    "curated": 14
  },
  "categories": {
    "AI Infrastructure": [ ... ],
    "LLM & Foundation Models": [ ... ]
  },
  "dynamic_categories": {
    "AI for Energy": [ ... ]
  }
}
```

## Critical Rules

- **Output JSON only in this stage.** No prose, no markdown, no explanations. Save tokens.
- **Never fetch full articles.** Work only with titles and snippets from prescore output.
- **For the 3-5 highest-scored items overall**, you may do ONE follow-up search each to get more context. This is the only place where additional search tokens are spent.
- **If USER.md is empty**, skip user_relevance scoring (set all to 1) and skip dynamic categories.
