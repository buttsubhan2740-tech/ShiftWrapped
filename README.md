<h1 align="center">🎬 ShiftWrapped</h1>
<p align="center"><b>Spotify Wrapped, but for your work shift.</b></p>
<p align="center">
An AI agent that quietly watches your workday and, when you ask, hands you a polished
end-of-day report — <i>and</i> a growing dataset of how you actually work.
</p>

---

## What it does
You finish your shift, say **"do my EOD report"**, and ShiftWrapped:
- 📂 sees which **projects/files** you touched
- ⏱️ tells you your **real time in each app** (CapCut, browser, Slack…)
- 💬 summarizes your **Slack** client conversations (optional)
- ✅ pulls **ClickUp** tasks + time (optional)
- 📝 writes it all into a clean report in **three formats** — Markdown, Word (.docx), and plain text (.txt)
- 📊 appends one structured record to a portable **dataset** (`eod-history.jsonl`) for your
  own agentic workflows and model training

A portable, self-contained agent that turns a workday into a clear **end-of-day report** *and*
a growing structured dataset for agentic use and model training.

It analyses, for a configurable shift (default **6 PM → 3 AM**, crossing midnight):
- **Files edited** across your work folders
- **Real app/editing time** (from a lightweight background logger)
- **Slack** client communications (optional)
- **ClickUp** tasks + time (optional)

…then writes a Markdown + Word report and appends one JSON record to a master dataset
(`eod-history.jsonl`) that you can carry to any AI platform.

> **Privacy:** this repo ships with **no personal data** — only fictional samples. Your real
> config, logs, reports, and dataset are git-ignored. See `.gitignore`.

## Layout
```
.
├─ SYSTEM_PROMPT.md          # the agent's brain — paste into any AI platform
├─ config.example.json       # copy to config.json and edit for your machine
├─ scripts/
│  ├─ _config.ps1            # shared config loader
│  ├─ collect-activity.ps1   # scans folders for the shift window + merges app-time
│  ├─ activity-logger.ps1    # background sampler (1/min) -> real app-time
│  ├─ start-logger.vbs       # launches the logger hidden at login
│  ├─ make-docx.template.js  # renders the Word (.docx) report
│  ├─ md-to-txt.ps1          # converts the report to clean plain text (.txt)
│  └─ append-history.ps1     # appends/updates one record in the master dataset
├─ data/
│  ├─ schema.json            # record structure (validation + training)
│  └─ sample/                # fictional sample dataset
└─ reports/sample/           # fictional sample report
```

## Quick start
1. **Configure:** copy `config.example.json` → `config.json` and set `scanRoots`, `shiftStart`,
   `shiftEnd`, `logDir`, `reportsDir`, `dataDir`, and (optional) `slackUserId`.
2. **Start the logger** (Windows, no admin): create a shortcut to `scripts/start-logger.vbs`
   in your Startup folder (`shell:startup`) and run it once. It writes
   `logDir/activity-<date>.csv` (idle time skipped).
3. **Generate a report manually (data only):**
   ```
   powershell -ExecutionPolicy Bypass -File scripts/collect-activity.ps1 -Date 2026-01-15
   ```
4. **Use with an AI agent:** load `SYSTEM_PROMPT.md` as the system prompt, then ask
   "do my EOD report". It collects → writes the report → appends to `eod-history.jsonl`.

## The master dataset — `eod-history.jsonl`
JSON Lines (one self-describing record per shift). Trivially consumable by any LLM, fine-tuning
pipeline, pandas, or agent. See `data/schema.json` for fields and `data/sample/` for an example.

## Requirements
- **PowerShell** (Windows) for collection + logging.
- **Node.js + `docx`** (`npm install -g docx`) for the Word document (optional).
- Optional: Slack / ClickUp tool access on your AI platform for those sections.

## Portability
`SYSTEM_PROMPT.md` is vendor-neutral. On Claude it can use Slack/ClickUp connectors by name; on
other platforms substitute any equivalent search tool or omit those sections — the file/app-time
core works everywhere.

## License
MIT — see `LICENSE`.
