#!/usr/bin/env bash
# ============================================
# AI News Radar — Pre-Score Script
# ============================================
# Filters and scores raw search results WITHOUT using any LLM.
# Input:  JSON array of search results (stdin or file)
# Output: Filtered, scored, deduplicated JSON (stdout)
#
# Usage:
#   cat raw_results.json | bash prescore.sh
#   bash prescore.sh raw_results.json
#   bash prescore.sh raw_results.json --threshold 3
#
# Requires: jq (https://jqlang.github.io/jq/)
# ============================================

set -euo pipefail

# --- Configuration ---
THRESHOLD="${PRESCORE_THRESHOLD:-3}"
MAX_OUTPUT="${PRESCORE_MAX_OUTPUT:-20}"

# --- Input handling ---
if [ -n "${1:-}" ] && [ -f "${1:-}" ]; then
    INPUT_FILE="$1"
    shift
elif [ ! -t 0 ]; then
    INPUT_FILE="/dev/stdin"
else
    echo "Usage: prescore.sh <input.json> [--threshold N]" >&2
    echo "  or:  cat results.json | prescore.sh" >&2
    exit 1
fi

# Parse optional flags
while [ $# -gt 0 ]; do
    case "$1" in
        --threshold)
            if [[ "$2" =~ ^[0-9]+$ ]]; then
                THRESHOLD="$2"
            else
                echo "Error: --threshold must be a positive integer, got '$2'" >&2
                exit 1
            fi
            shift 2 ;;
        --max)
            if [[ "$2" =~ ^[0-9]+$ ]]; then
                MAX_OUTPUT="$2"
            else
                echo "Error: --max must be a positive integer, got '$2'" >&2
                exit 1
            fi
            shift 2 ;;
        *)  shift ;;
    esac
done

# --- Tier 1 domains (highest authority, +3 points) ---
TIER1_DOMAINS='openai.com|anthropic.com|deepmind.google|ai.meta.com|blogs.nvidia.com|nvidia.com/blog|microsoft.com/en-us/research|microsoft.com/ai|machinelearning.apple.com|technologyreview.com|theverge.com|techcrunch.com|arstechnica.com|wired.com|404media.co|theinformation.com|bloomberg.com|reuters.com|cnbc.com'

# --- Tier 2 domains (community signals, +2 points) ---
TIER2_DOMAINS='news.ycombinator.com|reddit.com|huggingface.co|arxiv.org|venturebeat.com|semafor.com|theregister.com|zdnet.com'

# --- AI keyword filter (must match at least one) ---
AI_KEYWORDS='artificial intelligence|machine learning|deep learning|neural network|large language model|LLM|GPT|Claude|Gemini|Grok|transformer|diffusion model|reinforcement learning|AI agent|AI safety|AI alignment|AI regulation|foundation model|open.source model|fine.tun|RAG|retrieval augmented|vector database|embedding|inference|training|NVIDIA|OpenAI|Anthropic|DeepMind|Meta AI|Mistral|DeepSeek|Llama|robotics|autonomous|computer vision|natural language|NLP|MLOps|AI chip|AI infrastructure|AI startup|AI funding|AI policy|generative AI|GenAI|multimodal|RLHF|AI governance|Perplexity|Cursor|Copilot|chatbot|chat.?bot|AI model|AI data.?center|AI power|GPU cluster|AI search|AI coding|AI assistant|xAI|Cohere|AI Pentagon|AI military|AI defense|AI energy|AI regulation|frontier model|model release|model benchmark|AI IPO|AI valuation'

# --- Impact keywords (bonus points) ---
IMPACT_KEYWORDS='launch|release|announce|introduce|unveil|acquire|merger|funding|raise|billion|million|regulation|ban|breakthrough|open.source|benchmark|state.of.the.art|SOTA|partnership|deploy|IPO|valuation|series [A-F]|contract|sign|deal|policy|executive order|lawsuit|sue'

# ============================================
# Main processing pipeline
# ============================================

# Count total input items before processing
TOTAL_INPUT=$(jq 'if type == "array" then length else 1 end' "$INPUT_FILE")

jq -r '

# Ensure input is an array
if type == "array" then . else [.] end

' "$INPUT_FILE" | jq --arg tier1 "$TIER1_DOMAINS" \
      --arg tier2 "$TIER2_DOMAINS" \
      --arg ai_kw "$AI_KEYWORDS" \
      --arg impact_kw "$IMPACT_KEYWORDS" \
      --argjson threshold "$THRESHOLD" \
      --argjson max_output "$MAX_OUTPUT" \
      --argjson total_input "$TOTAL_INPUT" '

# ============================================
# Step 1: Normalize fields
# ============================================
[ .[] | {
    title: (.title // .name // "untitled"),
    snippet: (.snippet // .description // .abstract // ""),
    url: (.url // .link // .href // ""),
    source: (.source // .domain // ""),
    published: (.published // .date // .publishedDate // ""),
    raw_score: 0
} ]

# ============================================
# Step 2: AI keyword filter
# ============================================
| [ .[] | select(
    (.title + " " + .snippet)
    | ascii_downcase
    | test($ai_kw; "i")
) ]

# ============================================
# Step 3: Score each item
# ============================================
| [ .[] |
    # Source tier scoring
    .raw_score = (
        if (.url | test($tier1; "i")) then 3
        elif (.url | test($tier2; "i")) then 2
        else 1
        end
    )
    # Impact keyword bonus
    + (
        if ((.title + " " + .snippet) | ascii_downcase | test($impact_kw; "i"))
        then 2
        else 0
        end
    )
    # Recency penalty: items older than 7 days get -2
    + (
        if (.published != "" and (.published | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}"))) then
            ((.published | strptime("%Y-%m-%d") | mktime) as $pub_ts |
            (now - $pub_ts) as $age_seconds |
            if ($age_seconds > 604800) then -2   # older than 7 days
            elif ($age_seconds > 172800) then -1 # older than 48 hours
            else 0
            end)
        else 0
        end
    )
]

# ============================================
# Step 4: Title-based deduplication
# ============================================
# Group by simplified title (lowercase, strip punctuation, first 60 chars)
# Keep the highest-scoring item from each group
| group_by(
    .title | ascii_downcase | gsub("[^a-z0-9 ]"; "") | .[:60]
)
| [ .[] |
    length as $group_size |
    sort_by(-.raw_score) | .[0]
    | . + {duplicate_count: ($group_size - 1)}
    # Bonus for items that appeared multiple times (multi-source signal)
    | .raw_score = .raw_score + (if .duplicate_count > 0 then 2 else 0 end)
]

# ============================================
# Step 5: Filter by threshold and sort
# ============================================
| [ .[] | select(.raw_score >= $threshold) ]
| sort_by(-.raw_score)
| .[:$max_output]

# ============================================
# Step 6: Output with metadata
# ============================================
| {
    prescored_at: (now | todate),
    threshold: $threshold,
    total_input: $total_input,
    total_output: length,
    items: .
}
'
