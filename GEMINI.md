# Global Engineering & Quality Standards (Django / DRF / Celery)

Non-negotiable baseline rules for all Python/Django/DRF/Celery repositories. Workspace `AGENTS.md` files may add project-specific constraints, never weaken these.

## 1. Security (OWASP ASVS Level 1 — Fail-Closed)

- **Explicit Auth & No IDOR:** Every DRF view/viewset must declare explicit `permission_classes` (`AllowAny` only on intentionally public endpoints such as login, token exchange, and health checks) and enforce tenant + object-level ownership checks.
- **No `DEBUG` Auth Bypass:** Never gate authentication or permission checks on `settings.DEBUG`; always enforce `request.user.is_authenticated` and authorization regardless of `DEBUG`.
- **No Default-Tenant Auto-Enrollment:** Never auto-assign unassigned users to a default tenant, organization, or role; fail closed with `403 Forbidden` or an empty queryset.
- **Least-Privilege Actions & Metadata:** Restrict expensive operations (checksum validation, exports, bulk jobs) and sensitive infrastructure metadata (internal filesystem paths, storage buckets, internal hostnames) to authorized/admin roles.
- **Safe Parsing Only:** Never use `ast.literal_eval`, `eval`, `exec`, or `pickle` on untrusted or backup/import payloads; parse strictly with `json.loads` and validate expected types/schemas.
- **Injection & Secret Hygiene:** Never pass untrusted input into file paths (enforce safe containment checks), raw SQL, or `subprocess(..., shell=True)`; never hardcode secrets (read from environment, secret files, or secret managers).
- **Locked Production Dependencies:** Keep production dependencies exact-pinned with hashes (`requirements/*.txt`, lockfiles) and free of known vulnerabilities.

## 2. Reliability & Performance (ISO/IEC 25010)

- **Post-Commit Celery Dispatch:** Never call `.delay()` or `.apply_async()` directly when a task depends on DB records written in the same request/transaction. Wrap dispatch in `transaction.on_commit(lambda ...: task.delay(...))` with early-bound arguments, and handle broker errors cleanly without leaving stale locks or orphaned `PENDING` rows.
- **True Pagination:** Never truncate list views or APIs with fixed slices like `qs[:100]`. Use Django `Paginator` (preserving active search/filter query parameters) and DRF pagination.
- **Single-Query Aggregations:** Never execute multiple `.count()` queries against the same model/queryset in dashboards or summary endpoints; combine conditional counts into one `.aggregate(total=Count('id'), ...)` using `Count(..., filter=Q(...))`.
- **Bounded Memory & Caching:** Never rebuild heavy archives, packages, or exports in RAM on every request; cache deterministic artifacts (with invalidation keys), serve pre-built files, or stream responses.
- **Settings Isolation:** `settings/__init__.py` must respect `DJANGO_SETTINGS_MODULE` and test runners (`pytest` / `manage.py test`) and never crash into production settings when `DEBUG` is unset.

## 3. Testing Architecture (Test Pyramid)

- **Unit (`test_services.py`):** Test pure business logic, validators, encryption, path containment, settings isolation, and strict payload parsers without HTTP overhead.
- **Integration (`test_api.py`, `test_views.py`, `test_tasks.py`):** Test DRF endpoints, UI views, query counts, pagination, RBAC permission matrices, and Celery `transaction.on_commit` behavior against the test database.
- **E2E / Smoke:** Reserve multi-step end-to-end tests for critical user and system flows only.

## 4. Definition of Done (Clean as You Code)

Before QA handoff, every change must pass in an isolated environment (without relying on `DEBUG=True` or a local `.env`):
1. `ruff check .` (with `E`, `F`, `DJ`, and `S` rules enabled)
2. `python manage.py check --deploy --fail-level WARNING` (with any dev-only warnings explicitly accounted for)
3. `pytest` (full suite passing)
4. `pip-audit` (zero known vulnerabilities in locked production dependencies)
