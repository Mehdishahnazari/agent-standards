---
name: django-pre-qa-auditor
description: >-
  Structured pre-QA audit checklist for Django/DRF/Celery changes aligned with
  OWASP ASVS Level 1 and ISO/IEC 25010, covering auth/RBAC/IDOR, unsafe parsing,
  pinned dependencies, Celery transaction.on_commit, pagination, query efficiency,
  artifact caching, and settings isolation. Use before QA handoff or diff review.
---

# Django Pre-QA Auditor

Audit the target `git diff` or modules against **OWASP ASVS Level 1** and **ISO/IEC 25010** before QA handoff.

## 1. Security Audit (OWASP ASVS Level 1)

- **Authentication & `DEBUG` Isolation:** Verify every endpoint/view enforces explicit `permission_classes` or `@login_required`, with zero `settings.DEBUG` auth or permission bypasses.
- **Tenant Isolation, RBAC & IDOR:** Verify object-level ownership and active tenant membership checks on every view/action; confirm unassigned users are never auto-enrolled into a default tenant/role (fail closed with `403` / empty queryset).
- **Least-Privilege Actions & Metadata:** Confirm expensive actions (validation, exports) and sensitive infrastructure metadata (internal server paths, bucket names) are hidden or restricted from non-admin/read-only roles.
- **Unsafe Parsing & Deserialization:** Search for `ast.literal_eval`, `eval`, `exec`, and `pickle`; require strict `json.loads` with schema/type validation.
- **Injection & Secrets:** Confirm no untrusted input reaches filesystem paths, raw SQL, or `subprocess(..., shell=True)`, and no secrets or tokens are hardcoded.
- **Supply Chain:** Verify production dependencies are exact-pinned with hashes and run `pip-audit`.

## 2. Reliability & Performance Audit (ISO/IEC 25010)

- **Reliability (`transaction.on_commit`):** Search for `.delay(` and `.apply_async(`; confirm DB-dependent dispatches are wrapped in `transaction.on_commit(...)` with early-bound arguments and clean broker-failure handling.
- **Performance — Pagination:** Search for fixed list slicing (`[:100]`, `[:50]`); require Django `Paginator` (preserving active filter/search query params) or DRF pagination.
- **Performance — Query Efficiency:** Check dashboards/summaries for repeated `.count()` calls on the same model (require single-query `aggregate(Count(..., filter=Q(...)))`) and check list/detail paths for N+1 queries (`select_related` / `prefetch_related`).
- **Performance — Heavy I/O & Memory:** Check archive/export/download views for per-request in-RAM builds (`tarfile`, `zipfile`, `BytesIO`); require caching with invalidation, pre-built files, or streaming.
- **Portability & Deployment Readiness:** Verify `settings/__init__.py` respects `DJANGO_SETTINGS_MODULE` and `pytest`/`test` without crashing when `DEBUG` is unset.

## 3. Clean as You Code Verification Gates

Run in an isolated environment (`DEBUG` unset):
1. `ruff check .` (including `DJ` and `S` rules)
2. `python manage.py check --deploy --fail-level WARNING` (separate expected dev-only warnings from real issues)
3. `pytest`
4. `pip-audit`

## Output & Certificate Generation

Group findings by severity:
- **HIGH:** Auth/DEBUG bypasses, IDOR, auto-enrollment, unsafe parsing (`ast.literal_eval`/`eval`/`pickle`), missing `on_commit` on critical writes, settings crashes, failing checks/tests, vulnerable dependencies.
- **MEDIUM:** Fixed slicing instead of pagination, repeated `.count()` queries, N+1 queries, uncached heavy I/O, leaked infra metadata.
- **LOW:** Minor maintainability gaps, dev-only deploy warnings.

If zero `HIGH` or `MEDIUM` issues remain and all Clean as You Code gates pass:
1. Conclude with `PRE-QA AUDIT: PASS`.
2. Fill out the certificate template at `../../CERTIFICATION_TEMPLATE.md` (`~/agent-standards/CERTIFICATION_TEMPLATE.md`) using observed repo name, branch, `git rev-parse HEAD` SHA, UTC date, and exact command/test results, stamping `CERTIFIED: PASS`.
3. Write the completed certificate to `QA_CERTIFICATE.md` (when requested for handoff) or print the filled certificate block directly in the QA handoff summary.

If any `HIGH` or `MEDIUM` issue remains or any gate fails, mark the certificate block `REJECTED: FAIL` and list every blocking finding.
