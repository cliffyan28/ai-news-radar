# Contributing to AI News Radar

Thanks for your interest! Here's how to contribute.

## Ways to Contribute

### 1. prescore.sh Improvements
The pre-scoring script is the backbone of token efficiency. Ideas welcome:
- Better keyword lists for AI-related filtering
- Smarter title dedup logic (fuzzy matching)
- New source tier definitions
- Performance optimizations

### 2. New Category Templates
Create industry-specific classification frameworks:

```yaml
- name: "AI for Education"
  emoji: "📚"
  keywords: ["edtech AI", "adaptive learning", "AI tutoring", "LLM education"]
```

### 3. Language Quality
Native speakers: help improve digest output for your language. Open an issue with:
- Language code (e.g., `zh`, `es`, `ja`)
- Example of awkward output
- Suggested improvement

### 4. Search Strategy Templates
Write new search query patterns for specific AI domains or geographies.

### 5. Bug Reports
Open an issue with:
- Your OpenClaw version and LLM model
- What you expected vs what happened
- Relevant config settings
- Output of `jq --version` if prescore-related

## Pull Request Process

1. Fork the repo
2. Create a branch (`feature/my-improvement`)
3. Test with your own OpenClaw agent
4. Open a PR with a clear description

## Code of Conduct

Be kind. Be constructive. We're all building the future of AI-powered information together.
