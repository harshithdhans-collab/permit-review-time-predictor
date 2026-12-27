# 1-Day Industry Project Planner: Permit Review-Time Predictor

Prepared for Harshith. 8 working hours, fresher level, built with a coding agent. Tool and dataset details come from general knowledge: verify each link and dataset before you commit.

## 1. Why you are doing this (the simple version)
- **The problem:** Y Combinator's Winter 2027 Requests for Startups asks for "AI for City Hall". Building permits are slow, cities still do most of the checking by hand, and delays cost money.
- **Your build:** A small API that (a) predicts how many days a permit will take and (b) pre-checks an application for missing information.
- **Why it works for you:** It uses real messy public data, and it covers data engineering, ML, AI engineering, and cloud/DevOps in one repo.
- **What a recruiter or founder sees:** A public repo, a live URL, honest numbers, and a clear link to a problem YC says it wants solved.
- **Honest scope:** One day produces an MVP, not a production system. Say so in the README. That honesty is part of the signal.

## 2. What you earn by the end of the day

### Skills you can truthfully claim
- Data cleaning and validation on a real public dataset
- Baseline-vs-model ML evaluation with a time-based split
- LLM extraction with a deterministic rule checker (LLM advisory, rules authoritative)
- REST API with FastAPI and Pydantic
- Docker, CI/CD with GitHub Actions, and a free-tier cloud deploy
- Basic observability (health check and metrics endpoint)

### Proof artifacts
- Public GitHub repo with a README, architecture diagram, and model card
- Live API URL with auto-generated docs
- A results table: your model vs. a naive baseline
- A data-quality report (rows rejected, by reason)
- A LinkedIn post and one resume bullet

> **Titles this supports:** AI Engineer Intern, Applied AI / AI Systems Intern, Backend Engineer Intern (AI-adjacent). It does not support "ML Engineer" or "Computer Vision Engineer" claims yet.

## 3. Night-before checklist (30 minutes, do not skip)
- [ ] Pick the city dataset: search "building permits open data" for a city with a public API (NYC, Chicago, and San Francisco commonly publish these). Confirm it has both a filing date and an issue/approval date. If it lacks either, pick another city.
- [ ] Download 50k to 200k rows as a local file so a flaky API cannot waste your morning.
- [ ] Install: Python 3.11, Git, Docker, Ollama with a small model pulled, and your coding agent.
- [ ] Create a GitHub account repo (empty, public) and a free account on one deploy platform (Render, Fly.io, or Railway).
- [ ] Write the agent rules from section 7 into the agent's instruction file.

## 4. The 8-hour plan
Learning is capped at about 60 minutes total, done just-in-time inside the blocks below. Take breaks outside these 8 hours.

### Block 1 (0:00 to 0:30): Spec and tests first
- Write a one-page spec: input fields, target (days from filing to issue), output JSON.
- Write 5 to 8 acceptance tests before any code (for example: `/health` returns 200, `/predict` rejects a missing permit type, cleaning drops rows with issue date before filing date).
- Commit the spec and failing tests.
- **Done when:** repo is public and tests exist.

### Block 2 (0:30 to 2:00): Data engineering
- Load the raw file into DuckDB or SQLite.
- Profile it: null counts, duplicate IDs, date formats, weird categories, free-text columns.
- Build a cleaning step with Pydantic validation. Every rejected row gets a reason code.
- Output a short data-quality report (counts by reason).
- *Just-in-time learning (20 min):* pandas or polars basics for cleaning.
- **Done when:** a clean table exists, plus a report showing how many rows were dropped and why.

### Block 3 (2:00 to 3:30): Machine learning
- Baseline first: predict the median days per permit type. Record its error (MAE).
- Model second: LightGBM or scikit-learn gradient boosting on permit type, borough/district, filing month, estimated cost, and similar columns.
- Split by time (train on older permits, test on newer). Never split randomly.
- Report MAE for baseline vs. model. If the model does not beat the baseline, say so. That is still a valid result.
- *Just-in-time learning (20 min):* scikit-learn time-series splits and what MAE means.
- **Done when:** one results table exists and one command reproduces it.

### Block 4 (3:30 to 4:45): AI engineering
- Use a local LLM (Ollama) to extract structured fields from the free-text work description (for example: scope of work, whether structural changes are mentioned).
- Add a deterministic rule layer that checks required fields for the permit type and returns a list of missing items. The rules decide. The LLM only suggests.
- Hand-label 50 rows as a small gold set and report extraction accuracy on it.
- **Done when:** `/precheck` logic returns missing-info flags, and you have an accuracy number from the gold set.

### Block 5 (4:45 to 6:00): FastAPI service
- Endpoints: `/predict`, `/precheck`, `/health`, `/audit` (append-only log of requests and results).
- Pydantic request and response schemas.
- Tests with FastAPI's `TestClient`, run until all acceptance tests pass.
- *Just-in-time learning (20 min):* FastAPI dependencies and Pydantic models.
- **Done when:** the auto-generated docs page works locally and tests are green.

### Block 6 (6:00 to 7:00): Cloud and DevOps
- Dockerfile: slim base image, non-root user, healthcheck.
- GitHub Actions: run tests on every push; build the image; deploy on merge to main.
- Deploy to a free tier. The LLM stage probably will not fit in free-tier memory, so ship the API with the LLM stage behind a switch (on locally, off in the cloud) and say so in the README.
- Add a `/metrics` endpoint (request count and latency).
- **Done when:** a public URL returns 200 on `/health`.

### Block 7 (7:00 to 8:00): Evidence and publish
- README: problem, YC link, architecture diagram, how to run, results table, limitations.
- Model card (one page): data source, split, metrics, known weaknesses.
- 60 to 90 second screen recording of the API docs page doing a prediction.
- Post on LinkedIn (template in section 8) and pin the repo.
- **Done when:** the post is live and the repo is pinned.

## 5. Tools: what to use, for what, and why
| Job | Tool | Why this one |
| :--- | :--- | :--- |
| Language | Python 3.11 | Industry default for AI and backend work |
| Data store | DuckDB or SQLite | Zero setup; fast on a few hundred thousand rows |
| Cleaning | pandas or polars | Standard for tabular cleaning |
| Validation | Pydantic v2 | Typed schemas; you already know it |
| ML | scikit-learn, LightGBM | Strong tabular baselines; easy to explain |
| Local LLM | Ollama | Free, runs offline, matches the "air-gapped" theme in YC's list |
| API | FastAPI | Most common Python API framework in AI postings |
| Tests | pytest, TestClient | Shows engineering discipline |
| Container | Docker | Required skill for deployment roles |
| CI/CD | GitHub Actions | Free, and recruiters recognise it |
| Hosting | Render, Fly.io, or Railway (free tier) | Fastest path to a public URL; move to AWS later |
| Metrics | Prometheus-style `/metrics` | Basic observability proof |
| Coding agent | Your agent of choice | Speeds typing; you own the review |

## 6. Problems you may face and what to do
| Problem | Likely cause | Fix |
| :--- | :--- | :--- |
| Dataset has no issue date | Wrong dataset | Switch city; do not invent a target |
| Model barely beats baseline | Weak features, small signal | Report it honestly; add one feature (for example season or backlog size); stop after one iteration |
| Metrics look too good | Leakage, such as using a column only known after approval | Remove post-decision columns; re-run with a time split |
| Agent writes code you cannot explain | Prompt too vague | Shrink the task; ask for one function and a test |
| Local LLM is slow or wrong | Small model | Keep the rules layer authoritative; cut the LLM stage if time runs out |
| Docker image fails on deploy | Missing port or env var | Read the platform logs first; check the `PORT` setting |
| Free tier runs out of memory | LLM in the image | Turn the LLM stage off in cloud mode |
| CI fails only on the server | Path or version mismatch | Pin the Python version; run the tests in Docker locally |
| You are behind schedule | Over-scoping | Use the cut list below |

> **Cut list, in this order:** quantile intervals, LLM stage, cloud deploy polish. **Never cut** the baseline comparison, the time-based split, or the tests.

## 7. Agent control rules (paste into your agent's instructions)
- I write the spec and acceptance tests first. You implement.
- One small task at a time. Show a diff.
- Do not claim a metric unless one command reproduces it.
- Explain each new function in two sentences.
- No secrets in code. Parameterized SQL only.
- If something is unclear, ask before guessing.

**Your side of the loop:** read every diff; explain each function aloud before merging; break one thing on purpose and predict the failure message.

## 8. Publish: resume, LinkedIn, founder outreach

**Resume bullet (fill in only measured values):**
> Built a permit review-time predictor and pre-check API on [N] real [city] permits; gradient-boosted model reduced MAE by [X]% vs. median baseline on a time-based holdout; LLM field extraction scored [Y]% on a 50-row hand-labeled set; containerized, CI/CD to [platform].

**LinkedIn post structure (about 120 words):**
1. The problem, and the YC request it connects to.
2. What you built, in one line.
3. Two numbers (model vs. baseline; extraction accuracy).
4. One honest limitation.
5. Repo and live link.

**Founder outreach (3 lines):** who you are; what you built and its link; one specific question about their product. Find targets in the YC startup directory by searching for permit and government-software companies. Send a few, not hundreds.

## 9. Success checklist (end of day)
- [ ] Public repo with README and diagram
- [ ] Tests green in CI
- [ ] Live `/health` URL
- [ ] Results table with baseline vs. model
- [ ] Data-quality report
- [ ] Model card with limitations
- [ ] LinkedIn post live; repo pinned

## 10. After day one
- **Week 2:** add RAG over zoning or building-code text; compare two models on cost and accuracy.
- **Month 2:** move the deploy to AWS (container service) with infrastructure defined in Terraform, and add tracing.
- **Keep in view:** the larger goal is a repo that a recruiter can verify in 60 seconds. Every extra feature is secondary to that.