# Stage 1: Collect

## Goal
Gather raw AI news from the web using structured search queries. Output clean JSON for prescore.sh to process.

## Search Strategy

**You MUST run at least 5 search queries. Run ALL core queries first, then community queries, then optional queries until you reach at least 30 raw results total.**

Run the following search queries (adjust count based on config.yaml `max_search_queries`, default 8):

**Use the current year dynamically.** For example, if today is 2026-03-09, use "2026" in date-sensitive queries. Never hardcode a specific year.

**Time filter: When your search tool supports a time/freshness parameter, set it to the past 48 hours.** For example:
- Brave Search: use `freshness=pd` (past day) or `freshness=pw` (past week)
- Tavily: use `days=2`
- If the tool has no time filter, add "today" or "this week" to the query

### Core queries (always run ALL of these):
1. `AI news today {current_date}` — today's top AI stories
2. `OpenAI OR Anthropic OR Google AI announcement {current_date}` — major company news
3. `AI model launch OR release OR breakthrough {current_year}` — new models and research
4. `AI startup funding OR acquisition {current_year}` — venture and business moves
5. `AI regulation OR policy OR governance {current_year}` — policy and governance

### Community signal queries (run these next):
6. `site:news.ycombinator.com AI` — Hacker News AI discussions
7. `site:reddit.com artificial intelligence news` — Reddit ML community signals

### Personalized queries (if USER.md exists, run at least 1-2 of these):
8. Derive 1-2 search queries from USER.md interests/industry/role. Examples:
   - USER.md mentions "management consultant, GCC" → `AI consulting OR AI strategy Middle East {current_year}`
   - USER.md mentions "AI entrepreneurship" → `AI solopreneur OR one-person AI company OR AI startup bootstrap {current_year}`
   - USER.md mentions "healthcare" → `AI healthcare OR AI drug discovery {current_year}`

### Optional (if config allows more queries, or if you still have <30 results):
9. `AI chip OR GPU OR data center OR infrastructure {current_year}` — hardware and infra
10. `open source AI model release {current_year}` — open-source ecosystem
11. `AI agent OR AI assistant OR AI product launch` — applications and products
12. User-specific terms from `config.yaml` → `extra_search_terms`

### Backup queries (use if still under 30 results after all above):
13. `NVIDIA OR AMD OR Intel AI` — chip company news
14. `AI safety OR alignment research` — safety-focused news
15. `Meta AI OR Microsoft AI OR Apple AI` — big tech AI moves

## Minimum collection target

After running all your searches, count total results. **If you have fewer than 30 items, run additional queries from the optional/backup lists.** The prescore.sh filter typically removes 40-60% of results, so starting with 30+ is essential to have a useful digest.

## Output Format

After each search, extract results into this JSON structure:

```json
[
  {
    "title": "OpenAI launches GPT-5",
    "snippet": "First two sentences of the result description only.",
    "url": "https://openai.com/blog/gpt-5",
    "source": "openai.com",
    "published": "2026-03-07"
  }
]
```

## Critical Rules

- **Run ALL 5 core queries.** Do not stop after 2-3 queries.
- **Extract title + first 2 sentences ONLY.** Never fetch or read full articles at this stage. This saves thousands of tokens.
- **Combine all search results** from all queries into a single JSON array.
- **Do not filter, score, or summarize.** That is prescore.sh's job. Include everything, even if it seems off-topic — prescore.sh will handle filtering.
- **Save the combined JSON** to the temp file, then pass it to prescore.sh.
- If a search query returns 0 results, skip it and continue with others.
- If the search tool is not available, stop and report: "Search skill not configured. Please install Brave Search or Tavily."
