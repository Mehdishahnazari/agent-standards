# Global Engineering & Quality Standards (Django / DRF / Celery)

Non-negotiable baseline rules for all Python/Django/DRF/Celery repositories. Workspace `AGENTS.md` files may add project-specific constraints, never weaken these.

## 1. Security (OWASP ASVS Level 1 — Fail-Closed)

- **Multi-Tenant RBAC:** Never use global profile roles for tenant authorization; enforce active tenant membership roles strictly and block lower roles from modifying/assigning higher roles.
- **Explicit Auth & No IDOR:** Every DRF view/viewset must declare explicit `permission_classes` (`AllowAny` only on intentionally public endpoints such as login, token exchange, and health checks) and enforce tenant + object-level ownership checks.
- **No `DEBUG` Auth Bypass:** Never gate authentication or permission checks on `settings.DEBUG`; always enforce `request.user.is_authenticated` and authorization regardless of `DEBUG`.
- **No Default-Tenant Auto-Enrollment:** Never auto-assign unassigned users to a default tenant, organization, or role; fail closed with `403 Forbidden` or an empty queryset.
- **Least-Privilege Actions & Metadata:** Restrict expensive operations (checksum validation, exports, bulk jobs) and sensitive infrastructure metadata (internal filesystem paths, storage buckets, internal hostnames) to authorized/admin roles.
- **Safe Parsing Only:** Never use `ast.literal_eval`, `eval`, `exec`, or `pickle` on untrusted or backup/import payloads; parse strictly with `json.loads` and validate expected types/schemas.
- **Injection & Secret Hygiene:** Never pass untrusted input into file paths (enforce safe containment checks), raw SQL, or `subprocess(..., shell=True)`; never hardcode secrets (read from environment, secret files, or secret managers).
- **Locked Production Dependencies:** Keep production dependencies exact-pinned with hashes (`requirements/*.txt`, lockfiles) and free of known vulnerabilities.

## 2. Reliability & Performance (ISO/IEC 25010)

- **Concurrency & Locking:** Wrap shared state transitions in `transaction.atomic()` + `select_for_update()`. Dispatch Celery tasks via `transaction.on_commit(...)`. Always use unique `owner_token` for distributed locks.
- **Post-Commit Celery Dispatch:** Never call `.delay()` or `.apply_async()` directly when a task depends on DB records written in the same request/transaction. Wrap dispatch in `transaction.on_commit(lambda ...: task.delay(...))` with early-bound arguments, and handle broker errors cleanly without leaving stale locks or orphaned `PENDING` rows.
- **Network, DB & I/O:** Always set explicit timeouts and `redirect=False` on HTTP/DB clients. Never call unbounded `.read()`/`.read_bytes()` on uploads, backups, or archives. Never use `shell=True`.
- **True Pagination:** Never truncate list views or APIs with fixed slices like `qs[:100]`. Use Django `Paginator` (preserving active search/filter query parameters) and DRF pagination.
- **Single-Query Aggregations:** Never execute multiple `.count()` queries against the same model/queryset in dashboards or summary endpoints; combine conditional counts into one `.aggregate(total=Count('id'), ...)` using `Count(..., filter=Q(...))`.
- **Bounded Memory & Caching:** Never rebuild heavy archives, packages, or exports in RAM on every request; cache deterministic artifacts (with invalidation keys), serve pre-built files, or stream responses.
- **Settings & Imports:** Never put dynamic `if DEBUG:` or star-imports (`from .prod import *`) in `config/settings/__init__.py`. Keep it empty and set explicit `DJANGO_SETTINGS_MODULE` (`dev`/`prod`/`test`) in every entrypoint so settings never crash into production when `DEBUG` is unset.

## 3. Testing Architecture (Test Pyramid)

- **Unit (`test_services.py`):** Test pure business logic, validators, encryption, path containment, settings isolation, and strict payload parsers without HTTP overhead.
- **Integration (`test_api.py`, `test_views.py`, `test_tasks.py`):** Test DRF endpoints, UI views, query counts, pagination, RBAC permission matrices, and Celery `transaction.on_commit` behavior against the test database.
- **E2E / Smoke:** Reserve multi-step end-to-end tests for critical user and system flows only.

## 4. Definition of Done (Clean as You Code)

- **Clean-Env Verification:** Before finishing any task, always run `ruff check .`, isolated `pytest` (`env -u DEBUG -u DJANGO_SETTINGS_MODULE`), and `env -u DEBUG -u DJANGO_SETTINGS_MODULE python manage.py check --settings=config.settings.dev`.

Before QA handoff, every change must pass in an isolated environment (without relying on `DEBUG=True` or a local `.env`):
1. `ruff check .` (with `E`, `F`, `DJ`, and `S` rules enabled)
2. `python manage.py check --deploy --fail-level WARNING` (with any dev-only warnings explicitly accounted for)
3. `pytest` (full suite passing)
4. `pip-audit` (zero known vulnerabilities in locked production dependencies)

## 5. Standard Project Structure & Architecture Blueprint

- **Repository Layout:** Always organize backend/full-stack projects cleanly into `config/settings/{__init__.py (empty), base.py, dev.py, prod.py, test.py}`, `apps/<domain>/{models.py, policy.py, api/, ui/, services/, tasks/, tests/}`, `frontend/` (if SPA), `templates/components/`, `requirements/{base.in, dev.in, requirements.lock}`, `deploy/{docker/, nginx/, systemd/}`, `scripts/`, and `docs/{architecture/, runbooks/, qa/}`. Never mix Docker/Nginx/deployment configs, docs, or ad-hoc scripts into the repository root or `apps/`.
- **Thin Views, Shared Services (API/UI Parity):** Keep `api/views.py` and `ui/views.py` thin; place all business logic, state transitions, audit logging, and authorization guards in `services/` and `policy.py` so API and UI never diverge.
- **Explicit Settings Entrypoints:** Keep `config/settings/__init__.py` completely empty; set explicit `DJANGO_SETTINGS_MODULE` (`dev`, `prod`, or `test`) in `manage.py`, `wsgi.py`, `asgi.py`, `celery.py`, `pytest.ini`, CI, and Docker Compose files.
- **New Feature Checklist:** Every new feature or bug fix must include negative/security regression tests in `apps/<domain>/tests/` and pass `ruff check .`, `makemigrations --check --dry-run`, `env -u DEBUG -u DJANGO_SETTINGS_MODULE python manage.py check --settings=config.settings.dev`, and isolated `pytest`.

## 6. Bug-to-Rule Continuous Learning Loop

- **Post-Fix Pattern Check:** After fixing and verifying any systemic bug (security, RBAC, concurrency, API/UI parity, config/env, pagination/DoS, or data integrity — ignore one-off typos), inspect `~/.gemini/config/GEMINI.md` to see if that root-cause pattern is already prevented.
- **Propose New Guardrail:** If the pattern is missing, end your fix summary with a **"Proposed Global Rule"** block containing a single, concise, generalizable `NEVER / ALWAYS` line ready to append to `~/agent-standards/GEMINI.md`.
- **Confirmation Gate:** Never edit `GEMINI.md` silently; only append the new rule after the user replies "yes" / "add it", then remind the user to commit and push `~/agent-standards`.

- **UI Double-Submit Protection:** ALWAYS attach a delegated `POST` form submit guard (disabling submit controls on valid submit, preserving `event.submitter` `name`/`value`, resetting on `pageshow` `event.persisted`, and re-enabling async triggers only in `finally` on failure) unless opted out with `data-allow-resubmit="true"`.

- **UI Accessibility (Keyboard & Labels):** ALWAYS make custom interactive elements (`role="option"`, `menuitem`, etc.) keyboard-operable (`tabindex="0"`, `Enter`/`Space`/`Arrow`/`Escape` handlers, `aria-expanded`/`aria-selected`) and explicitly associate every form `<label for="...">` with its control's matching `id`.

- **Offline-Ready Static Assets:** NEVER rely on runtime browser compilers or external CDNs (such as `cdn.tailwindcss.com`) in templates; pre-compile and commit/package static CSS/JS bundles served locally via Django staticfiles.

- **No `DEBUG` Auth/RBAC Bypass:** NEVER weaken or bypass authentication, permissions, RBAC, or tenant isolation based on `settings.DEBUG`; always enforce fail-closed auth checks unconditionally.

- **Fail-Closed Pre-Validation:** ALWAYS validate every untrusted identifier, schema/DDL entry, and payload item upfront before opening database clients or mutating any target tables during restore/import jobs.

- **Hashed Lockfiles & CI Security Gates:** ALWAYS pin production Python dependencies in a SHA-256 hashed lockfile (`requirements.lock`) installed with `--require-hashes --no-deps` in Docker, and enforce blocking `pip-audit` and `bandit` SAST jobs in CI.

- **Fail-Closed Production Settings:** NEVER allow `DEBUG=True` or gate production `SECRET_KEY`, `ALLOWED_HOSTS`, database, or TLS/cookie security guards on `DEBUG` inside `config/settings/prod.py`; fail fast with `ImproperlyConfigured`.

- **Celery Soft Timeouts & Atomic Token Consumption:** ALWAYS catch Celery `SoftTimeLimitExceeded` (`BaseException`) alongside `Exception` in tasks so locks, statuses, and temp artifacts clean up reliably, and ALWAYS consume single-use tokens atomically via `cache.add(...)` before validation.

- **Fail-Closed Artifact Deletion & Masked Error Propagation:** ALWAYS complete external storage deletion before removing DB records or logging `SUCCESS` audit events, and ALWAYS mask credentials/tokens and drop raw exception chains (`raise ... from None`) before returning errors to API/UI responses, Celery backends, or control-plane callbacks.

- **Production Cache, Referrer & Renderer Hardening:** ALWAYS require a shared Redis `CACHES` backend (no `LocMemCache` fallback), set `SECURE_REFERRER_POLICY = 'same-origin'`, and exclude `BrowsableAPIRenderer` whenever `DEBUG` is `False`.

- **Atomic Rate-Limit / Lockout Counters:** NEVER use non-atomic `cache.get` + `cache.set` for login lockout or rate-limit counters; ALWAYS use `cache.add(key, 1, timeout=...)` followed by `cache.incr(key)` (handling `ValueError` if the key expires in between).
- **Strict Input Parsing & No Auto-Enrollment:** ALWAYS guard `int()`/`float()`/`uuid.UUID()` conversions and FK lookups with `try/except (ValueError, TypeError, ValidationError)` to return `400`/`404` instead of `500`, NEVER auto-enroll non-members into a tenant/business when granting permissions (fail closed), and ALWAYS read `settings.DEBUG` from `django.conf.settings` (never `request.DEBUG`) in exception handlers.

- **Celery `transaction.on_commit` & Post-Dispatch Audit:** ALWAYS dispatch `.delay()` / `.apply_async()` calls inside `transaction.on_commit(...)` with early-bound arguments (`lambda id=str(obj.id): ...`) to prevent `DoesNotExist` races, and ALWAYS record `SUCCESS` audit logs only after confirming post-commit broker dispatch succeeded (logging `FAILURE` on broker errors).

- **Explicit Env Reads Before Prod Validation:** NEVER validate required production secrets or service URLs (e.g., `CELERY_BROKER_URL`, `CELERY_RESULT_BACKEND`, `REDIS_URL`) against variables inherited from `base.py` defaults; ALWAYS re-read them explicitly with `env('VAR', default='').strip()` in `prod.py` before checking and raising `ImproperlyConfigured`.

- **Redis Cache Namespace Isolation:** ALWAYS set an explicit `KEY_PREFIX` (e.g., `env('CACHE_KEY_PREFIX', default='...')`) on `CACHES['default']` in production so cache keys and distributed locks never collide with Celery broker keys when sharing a Redis instance/DB.

- **Sanitized Exception Traceback Logging:** NEVER call `logger.exception(...)` or pass raw `exc_info=True` when exceptions may contain connection URIs or credentials; format the traceback explicitly and pass both message and traceback through `mask_credentials(...)` with `logger.error(...)`.

- **Stale Job Reapers & Temp Directory Cleanup:** ALWAYS schedule a periodic reaper for long-running `RUNNING` background jobs exceeding `CELERY_TASK_TIME_LIMIT` plus grace (transitioning to `FAILED`, clearing lock flags, and releasing owned locks), and ALWAYS delete temporary chunk directories under lock checks both when upload sessions transition to `EXPIRED` and in periodic cleanup tasks.
