# Permit Review-Time Predictor

A one-day MVP that predicts Chicago building-permit review time and pre-checks
applications for missing information. Built on the Chicago Building Permits
open-data dataset (`ydr8-5enu`, Socrata), updated daily, covering 2006–present.

## The problem

Y Combinator's Winter 2027 Requests for Startups asks for "AI for City Hall".
Building permits are slow, cities still do most of the checking by hand, and
delays cost money. This project is a small API that (a) predicts how many days
a permit will take and (b) pre-checks an application for missing information.

## What it does

- **`GET /`** — service status: `{"status": "ok", "service": "permit-review-time-predictor"}`
- **`GET /health`** — health check: `{"status": "ok"}`
- **`POST /predict`** — predicts review days from `permit_type`, `work_description`,
  and optional `reported_cost`. Uses a `HistGradientBoostingRegressor` trained
  on clean Chicago permit data with a median-per-`permit_type` baseline.
  Rejects unknown/extra fields (e.g. `issue_date`) with HTTP 422 via
  `Pydantic ConfigDict(extra="forbid")`.
- **`POST /precheck`** — deterministic missing-info pre-check. Rules are
  authoritative; an optional local Ollama stage sits behind `ENABLE_LLM` and
  only suggests, never overrides.
- **`GET /audit`** — append-only audit log of requests and results (SQLite,
  INSERT-only, no UPDATE/DELETE).
- **`GET /dashboard`** — read-only HTML view: non-leakage permit records,
  recent audit entries, metrics highlights. Labels transient 50k API data
  vs. persisted rows; falls back to the 5-row CSV fixture.
- **`GET /metrics`** — Prometheus plain-text metrics (request counts and
  latency histograms by endpoint/method/status).

## Data source

- **Chicago Building Permits** — `ydr8-5enu`, data.cityofchicago.org (official,
  updated daily, 2006–present).
- NYC `rbx6-tga4` was evaluated but excluded: it has no filing-date column, so
  `review_days` cannot be computed.

## Caveats

- **50k snapshot not persisted.** The 50,000-row API pull exists only
  transiently; no persisted 50k CSV snapshot is committed. Only
  `data/fixtures/permits_sample.csv` (5 rows) is committed. Data-quality
  metrics on the fixture are not statistically representative.
- **Gold set not committed.** `scripts/eval_gold_set.py` exists but no
  `data/gold_set.csv` is committed; the evaluation harness cannot run out of
  the box without a hand-labeled gold set.
- **Survivorship bias.** The dataset contains only issued/completed permits;
  pending and rejected permits are excluded. The model can only learn review
  time for permits that reach issuance.
- **Local Docker runtime not verified.** A `Dockerfile` (multi-stage,
  python:3.11-slim, non-root user, PORT-aware, HEALTHCHECK on `/health`,
  `ENABLE_LLM=false`) and `.dockerignore` exist, but local `docker build` /
  `docker run` verification has not been performed.
- **CD is unwired.** `.github/workflows/ci.yml` runs lint + test only; no
  Docker build/push/deploy step exists. No deploy targets are claimed.

## Test count

**127 tests** across 5 test files:
- `tests/test_api_acceptance.py` — 25
- `tests/test_clean_permits.py` — 20
- `tests/test_fetch_permits.py` — 20
- `tests/test_precheck.py` — 33
- `tests/test_train_eval.py` — 19

## Model card

See `docs/model_card.md` for data-source, leakage-denylist, split-strategy,
baseline, and limitations details.

## Run locally

```bash
pip install -r requirements.txt
python -m pytest tests/
python -m src.api.app  # PORT defaults to 8000; override with PORT env var
```

## Architecture & Verification

### End-to-end flow

```
fetch_permits.py  →  clean_permits.py  →  train_eval.py  →  src/api/app.py
  (Socrata API      (Pydantic v2 +     (chronological   (FastAPI: /predict,
   ydr8-5enu)        SQLite, leakage   split, baseline   /precheck, /audit,
   or CSV fallback)  denylist, labels)  vs HistGBM)       /dashboard, /metrics)
                                                    ↳ append-only SQLite audit log
```

- **Ingestion:** `scripts/fetch_permits.py` pulls `ydr8-5enu` from the Socrata API
  (auto mode with optional `X_APP_TOKEN` env; falls back to the CSV fixture on
  error), writes `data/manifest.json`.
- **Cleaning:** `src/data/clean_permits.py` validates with Pydantic v2,
  enforces a leakage denylist (`issue_date`, status/milestone, `processing_time`,
  `*_fee_*` columns, `id`, `review_days`), computes `review_days` labels, and
  persists clean/quarantined rows to SQLite with deterministic rejection codes
  (`missing_dates`, `duplicate_id`, `invalid_type`, `issue_before_filing`,
  `out_of_range_cost`).
- **Training/eval:** `src/ml/train_eval.py` uses a strict chronological split
  (no shuffle), compares a median-per-`permit_type` baseline against a
  `HistGradientBoostingRegressor`, asserts zero leakage columns in X, and saves
  the joblib model artifact.
- **Serving:** `src/api/app.py` exposes `/`, `/health`, `/predict`, `/precheck`,
  `/audit`, `/dashboard`, `/dashboard/summary`, `/metrics`. `/predict` rejects
  undeclared fields with HTTP 422 (`ConfigDict(extra="forbid")`). `/precheck`
  delegates to `src/precheck/engine.py` (rules authoritative; LLM strictly
  advisory and gated by `ENABLE_LLM=false`). `/audit` is append-only SQLite
  (parameterized INSERT, no UPDATE/DELETE). `/dashboard` is read-only HTML with
  non-leakage columns only and an explicit "transient 50k API data not
  persisted" label.

### Change approval & diff

**Approved by:** project owner (user)  
**Approved fixes (applied to `src/api/app.py`):**

| # | Change | File | Symbol | Reason |
|---|--------|------|--------|--------|
| 1 | Add `ConfigDict(extra="forbid")` | `src/api/app.py` | `PredictRequest` | Reject extra fields (e.g. `issue_date`) with HTTP 422 instead of silently ignoring |
| 2 | Add `GET /` route | `src/api/app.py` | `root()` | Return `{"status": "ok", "service": "permit-review-time-predictor"}` with 200 (was 404) |
| 3 | Resolve paths to project root | `src/api/app.py` | `_PROJECT_ROOT`, all `DEFAULT_*` constants | CWD-independent paths for `data/`, `models/`, `data/audit.db`, fixtures, manifest |

**Tests added (`tests/test_api_acceptance.py`):**
- `test_root_returns_200` — `GET /` returns 200 with correct body
- `test_predict_extra_field_returns_422` — `POST /predict` with `issue_date` returns 422

**Verification:** `python -m pytest -v` → 127 passed, 0 failed. `ENABLE_LLM=false`. Append-only `/audit` (INSERT-only SQLite) unchanged.

### Verified post-freeze changes

- `PredictRequest.ConfigDict(extra="forbid")` → `POST /predict` with extra
  fields (e.g. `issue_date`) returns **422** (previously returned 200).
- `GET /` returns **200** `{"status": "ok", "service": "permit-review-time-predictor"}`
  (previously returned 404).
- All `DEFAULT_*` paths (`data/`, `models/`, `data/audit.db`,
  `data/fixtures/permits_sample.csv`, `data/manifest.json`) resolve relative to
  `_PROJECT_ROOT` instead of CWD.
- **127/127 pytest tests pass** (`python -m pytest -v`), including the two new
  tests above. `ENABLE_LLM=false` for the run.

### Boundaries & known gaps

- **35 pre-existing Ruff lint issues** (`python -m ruff check src scripts tests`)
  across `src/` and `tests/`; none introduced by the post-freeze fixes.
- **50k API pull not persisted.** The 50,000-row fetch exists only transiently;
  no committed 50k CSV snapshot. Live checks used the 5-row persisted SQLite DB
  sample. Data-quality metrics on the fixture are not statistically
  representative.
- **Docker runtime not yet executed locally.** `Dockerfile` (multi-stage,
  python:3.11-slim, non-root user, PORT-aware, HEALTHCHECK on `/health`,
  `ENABLE_LLM=false`) and `.dockerignore` exist but `docker build` /
  `docker run` has not been run.
- **CI-only GitHub Actions.** `.github/workflows/ci.yml` runs lint + test only;
  no Docker build/push/deploy (CD) step exists. No deploy targets are claimed.
- **Survivorship bias.** Dataset contains only issued/completed permits;
  pending/rejected outcomes are not learnable.

### Verification commands (CMD / PowerShell)

```powershell
# Install dependencies
pip install -r requirements.txt

# Run full test suite
python -m pytest -v

# Lint check
python -m ruff check src scripts tests

# Format check
python -m ruff format --check src tests

# Start the API (PORT defaults to 8000)
python -m src.api.app

# With custom port
$env:PORT="8765"; python -m src.api.app
```

