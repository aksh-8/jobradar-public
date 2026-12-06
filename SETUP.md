# Getting started with JobRadar

JobRadar finds US software-engineering jobs, scores each one against your own resume facts, filters out roles you can't or don't want to take (no sponsorship, clearance required, low salary, and so on), and can email you a digest with outreach drafts. You run it on your own computer. Nothing personal is stored in this repository.

This guide takes about 20 minutes. Windows users can also follow [docs/SETUP.md](docs/SETUP.md), which has PowerShell versions of every step.

## 1. What you need

| Need | Why | Required? |
| --- | --- | --- |
| Python 3.12 or newer | Runs the API, dashboard and discovery agent | Yes |
| Git | To clone the repo | Yes |
| A [Google AI Studio](https://aistudio.google.com/apikey) API key (Gemini) | Scores jobs and writes cover letters. The free tier is enough to start. | Yes, for real scoring |
| A [Brave Search API](https://brave.com/search/api/) key | Finds jobs on LinkedIn, Indeed, Workday and company career sites | Optional |
| A Gmail app password or SendGrid key | Emails you the digest | Optional |
| Chrome or Edge | Score the job page you're looking at with the extension | Optional |
| Node.js 20+ | Only to run the extension's tests | Optional |

Without any keys the app still starts, the tests pass, and the dashboard works; it just can't score jobs for real.

## 2. Clone and install

macOS / Linux:

```bash
git clone <this-repo-url> jobradar
cd jobradar
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Windows (PowerShell):

```powershell
git clone <this-repo-url> jobradar
cd jobradar
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Check that everything works (no network or keys needed):

```bash
pytest -q
```

## 3. Create your private config

These two files are ignored by Git, so your keys and resume never get committed.

```bash
cp .env.example .env
cp config/resume_profile.example.json config/resume_profile.json
```

(On Windows use `Copy-Item` instead of `cp`.)

### 3a. `.env`: keys and preferences

Open `.env` and set at least:

- `GEMINI_API_KEY`: your Google AI Studio key.
- `RESUME_PROFILE_PATH=./config/resume_profile.json` (already set).
- `RESUME_PROFILE_ID=auto` so JobRadar picks the best resume variant per job.

Then adjust to taste:

- `MINIMUM_BASE_SALARY_USD`: jobs with a known salary below this are filtered out.
- `JOB_SEARCH_QUERIES`, `PRIORITY_COMPANIES`, `FDE_TARGET_COMPANIES`, `KNOWN_SPONSOR_COMPANIES`: the roles and companies you care about.
- `GREENHOUSE_BOARDS`, `LEVER_BOARDS`, `ASHBY_BOARDS`: company job boards to watch directly (free, no key). The format is `board-slug=Company Name`, separated by `|`. Check a slug works by opening `https://boards-api.greenhouse.io/v1/boards/<slug>/jobs` (or the Lever/Ashby equivalent) before adding it.
- `BRAVE_SEARCH_API_KEY`: optional, for broader search.
- Email settings (`EMAIL_PROVIDER`, `DIGEST_RECIPIENT_EMAIL`, `GMAIL_USERNAME`, `GMAIL_APP_PASSWORD` or the SendGrid ones): only if you want the digest emailed.

### 3b. `config/resume_profile.json`: your resume facts

JobRadar never reads your resume PDF. Instead you write down the facts it may use, in a structured file. Only these facts are sent to Gemini.

1. Fill in the `shared` section: your name, work authorization, salary floor, skills, experience, education, projects.
2. Add one entry in `profiles` per resume version you send out (one is fine). Give each a `profile_id`, `resume_name`, `headline`, `summary`, `target_roles` and `keywords`.
3. When everything is accurate, change `"status": "draft"` to `"status": "ready"`. Draft profiles are never used for scoring.

[docs/PROFILE.md](docs/PROFILE.md) explains every field and the validation rules. Check your file with:

```bash
python -c "from dotenv import load_dotenv; load_dotenv(); from backend.resume_store import configured_resume_catalog; print([(p.profile_id, p.status.value) for p in configured_resume_catalog().list_profiles()])"
```

Every profile should show `ready`. Don't put phone numbers, addresses or ID numbers in this file.

## 4. Run it

```bash
uvicorn backend.main:app --host 127.0.0.1 --port 8000 --reload
```

Open:

- Dashboard: http://127.0.0.1:8000/dashboard/
- Health check: http://127.0.0.1:8000/health
- API docs: http://127.0.0.1:8000/docs

Paste a job URL into **Quick score** on the dashboard to try it.

## 5. Install the browser extension (optional)

1. Open `chrome://extensions` (or `edge://extensions`).
2. Turn on **Developer mode**.
3. Click **Load unpacked** and pick the `extension` folder of this repo.
4. Pin JobRadar, open a job posting, and click the icon to score it.

The extension talks only to your local API at `127.0.0.1:8000`.

## 6. Find jobs automatically (optional)

Do a dry run first. It finds and scores jobs but never sends email:

```bash
python -m agent.discovery
```

When that looks right, send yourself a digest:

```bash
python -m agent.discovery --send-email
```

To run it every two hours:

- macOS / Linux: add a cron entry, for example `0 */2 * * * cd /path/to/jobradar && ./scripts/run_discovery.sh --limit 60 --send-email`. The script expects the virtual environment at `.venv`, and writes logs to `logs/`.
- Windows: use Task Scheduler with `scripts/run_discovery.ps1`, as described in [docs/OPERATIONS.md](docs/OPERATIONS.md#two-hour-scheduling-on-windows).

## 7. Make it yours

A few preferences are still in the code rather than in `.env`. Change them if they don't fit you:

- **Location ranking.** Jobs are ranked Los Angeles first, then US remote, California, East Coast, and the rest of the US. Edit `backend/location_policy.py` (the `_LOS_ANGELES_MARKERS` list and tier order) and `LOCATION_TIERS` in `agent/search_plan.py` to use your city.
- **Role families searched.** `ROLE_FAMILIES` and `COMBINED_ROLE_CLAUSE` in `agent/search_plan.py`.
- **Hard filters** (sponsorship, clearance, company size, salary): `backend/red_flag_scanner.py`, with thresholds in `.env`.
- **Cover-letter style:** `SYSTEM_PROMPT` in `agent/cover_letter.py`.

If you change the location or role code, update the matching tests in `tests/` and run `pytest -q`.

## Keeping your data private

- Never commit `.env`, `config/resume_profile.json`, `data/`, `logs/` or `private/`. They are in `.gitignore`; don't use `git add -f` on them.
- Keep the API bound to `127.0.0.1`. It has no login, so don't expose it to the internet. To reach it from your phone, use a private network such as Tailscale Serve (see [docs/OPERATIONS.md](docs/OPERATIONS.md#private-access-with-tailscale-serve)).

## Something not working?

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).
