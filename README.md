# JobRadar

JobRadar is a self-hosted job-search intelligence system. It combines a Chrome/Edge Manifest V3 extension that scores job postings in real time with a Python discovery agent that finds qualified roles, deduplicates them, and sends an actionable compiled email digest.

**New here? Start with [SETUP.md](SETUP.md).** It walks you through installing JobRadar, adding your own resume facts and API keys, and running it on your own machine.

Everything personal stays on your computer: `.env`, `config/resume_profile.json`, `data/`, `logs/` and `private/` are ignored by Git.

## Architecture

| Component | Responsibility | Technology |
| --- | --- | --- |
| Browser extension | Extract job postings, request scores, and render actions | Chrome/Edge MV3, vanilla JavaScript |
| Web dashboard | Score public US job links, review grounded outreach, generate cover letters, find public professional leads, and manage saved roles | Responsive HTML, CSS, and vanilla JavaScript |
| Backend API | Validate requests, scan hard filters, score roles, and persist events | Python 3.12, FastAPI, Uvicorn |
| AI inference | Score roles and draft cover letters | Gemini |
| Scoring alerts | Email the digest recipient after three scheduled discovery runs with scoring deferrals | SQLite and the configured email sender |
| Persistence | Store discovered, viewed, skipped, and applied roles | SQLite, aiosqlite |
| Discovery agent | Monitor verified ATS boards and bounded public-search gaps | Python, public ATS APIs, Brave Search |
| Digest delivery | Compose outreach guidance and send scheduled results | Gmail SMTP or SendGrid |

JobRadar uses one shared Python scoring engine for the extension and discovery agent instead of duplicating scoring logic because both clients must apply identical sponsorship, compensation, and quality rules.

## Build order

1. Repository foundation: `README.md`, `.env.example`, `.gitignore`, and `requirements.txt`
2. Database schema and migrations: `backend/database.py`
3. Structured resume catalog: `backend/resume_store.py`
4. Rule-based red-flag scanner and unit tests: `backend/red_flag_scanner.py`
5. Gemini scoring engine and unit tests
6. FastAPI backend, `/api/score`, and `/health`
7. Chrome/Edge extension: manifest, content parser, popup, and background worker
8. Standalone web dashboard for scores and application lifecycle management
9. Discovery, outreach, and email-digest agent
10. Integration tests
11. Final setup, operation, and troubleshooting documentation

## Quick start

See [SETUP.md](SETUP.md) for the full walkthrough. In short (macOS/Linux):

```bash
python3.12 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
cp config/resume_profile.example.json config/resume_profile.json
uvicorn backend.main:app --host 127.0.0.1 --port 8000 --reload
```

Open `http://127.0.0.1:8000/dashboard/`. Paste a public US job-posting URL into **Quick score**, or use the browser extension on the active page when a site blocks server-side extraction. The dashboard excludes closed and expired roles and shows verified-US roles only, ordered Los Angeles, US remote, California, East Coast, then the rest of the United States; score descending is used within each tier. The header reports both API and scheduled-discovery health. Every saved role displays the recommended resume, and **Outreach details** opens candidate-grounded recruiter, referral, and cold-email messages. The playbook can generate an on-demand cover letter with JobRadar's configured Gemini model and copy it without storing it. Its **Find people** action uses Brave public results to rank recruiter, hiring-manager, and relevant-team leads for manual verification; it does not open or scrape authenticated LinkedIn profiles. Applied roles appear only in the **Applied** view and are excluded from new/qualified/all views and future opportunity digests. Every card also has a confirmed, permanent **Delete** action for irrelevant roles. Keep the API process running. Real scoring uses the READY profiles in your private catalog, and `RESUME_PROFILE_ID=auto` picks the best resume variant for each job.

Scheduled discovery does not require SerpAPI. Verified Greenhouse/Ashby boards
run every two hours; seven broad US Brave queries, one fixed Apple careers
query, and one rotating priority-company query run every twelve hours.

## Common commands

```powershell
# All unit and integration tests
pytest tests -v

# Cross-component integration tests only
pytest tests -m integration -v

# Discovery dry run; never sends email
python -m agent.discovery

# Explicit digest delivery
python -m agent.discovery --send-email
```

## Documentation

- [Getting started](SETUP.md)
- [Windows setup details](docs/SETUP.md)
- [Private resume profile](docs/PROFILE.md)
- [Daily operation](docs/OPERATIONS.md)
- [Architecture and decision policy](docs/ARCHITECTURE.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)

## Security and production notes

- Never commit `.env`, API keys, Gmail app passwords, SendGrid credentials, SQLite databases, or resume documents.
- The extension will call a loopback-only backend by default. Do not expose the development server publicly without authentication, TLS, restrictive CORS, rate limiting, and secret management.
- Job pages and search providers can change markup, access rules, and terms. Parsers will fail explicitly and explain which source needs attention.
- Sponsorship value `UNKNOWN` is normally a manual-review state, not an automatic rejection. Configured known-sponsor companies remain application-eligible when a posting is silent; explicit no-sponsorship, citizenship/US-Person, ITAR, clearance, defense, sub-50-person company, and sub-$140,000 base signals remain hard filters.
