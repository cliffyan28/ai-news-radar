# Changelog

## [1.0.0] — 2026-03-07

### Added
- Four-stage pipeline: Collect → Pre-Score → Curate → Personalize
- `prescore.sh` (bash + jq) for zero-LLM keyword filtering, source scoring, and deduplication
- 5 base AI news categories: Infrastructure, LLM & Models, Applications & Products, Safety/Policy/Regulation, Ventures & Investments
- Dynamic industry categories auto-generated from USER.md (e.g., "AI for Finance", "AI for Energy")
- Custom category support via `config.yaml`
- 5-dimension LLM scoring: multi-source coverage, timeliness, impact, user relevance, category balance
- Multi-language output (agent generates digest in user's preferred language)
- USER.md-aware personalization (role, industry, interests, technical level)
- Weekly feedback loop: agent asks user preferences, saves to config
- Configurable summary depth (brief / standard / deep)
- Graceful error handling with fallback chain (prescore → direct LLM → error message)
- HEARTBEAT.md / cron integration for automated delivery
- Support for Feishu, Telegram, Email, WhatsApp, Slack delivery channels
- Config priority system: config.yaml > USER.md > built-in defaults
- Pipeline stats in digest footer (collected → pre-scored → curated)
