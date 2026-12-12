# Pre-QA Quality & Security Compliance Certificate

**Repository:** `<repo-name>`  
**Branch / PR:** `<branch-or-pr>`  
**Commit SHA:** `<short-or-full-commit-sha>`  
**Audit Date (UTC):** `<YYYY-MM-DD>`  
**Auditor:** `<agent-or-reviewer>`  

---

## 1. OWASP ASVS Level 1 (Security — Fail-Closed)

- [ ] **Auth & RBAC / No IDOR:** Every view/viewset declares explicit `permission_classes` and enforces object-level + tenant ownership checks.
- [ ] **No `DEBUG` Auth Bypass:** Authentication and authorization checks never depend on `settings.DEBUG`.
- [ ] **No Default-Tenant Auto-Enrollment:** Unassigned users fail closed (`403` / empty queryset) and are never auto-added to a default tenant or role.
- [ ] **Least-Privilege Actions & Metadata:** Expensive actions (validation, exports) and sensitive infra metadata (server filesystem paths, S3 buckets) are restricted/masked for non-admins.
- [ ] **Strict Safe Parsing:** Zero uses of `ast.literal_eval`, `eval`, `exec`, or `pickle` on untrusted payloads; strict `json.loads` with schema/type validation enforced.
- [ ] **Supply Chain & Secret Hygiene:** Production dependencies pinned with hashes (`pip-audit --strict`: `<N>` vulnerabilities); zero hardcoded secrets or unsafe path/SQL/shell inputs.

**Security Notes / Evidence:** `<summary or "None">`

---

## 2. ISO/IEC 25010 (Reliability & Performance)

- [ ] **Post-Commit Celery Dispatch:** DB-dependent `.delay()` / `.apply_async()` calls are wrapped in `transaction.on_commit(...)` with early-bound arguments and clean broker error handling.
- [ ] **Mandatory Pagination:** Zero fixed queryset slices (`qs[:100]`); Django `Paginator` (preserving search/filter params) or DRF pagination enforced.
- [ ] **Query Efficiency:** Dashboard/summary `.count()` calls consolidated into single `aggregate(Count(..., filter=Q(...)))` queries; list/detail paths verified via `django_assert_num_queries` (no N+1).
- [ ] **Bounded Memory & Caching:** Heavy archive/export downloads use caching with invalidation, pre-built artifacts, or streaming instead of per-request in-RAM builds.
- [ ] **Settings Isolation:** `settings/__init__.py` respects `DJANGO_SETTINGS_MODULE` and `pytest`/`test` runners without crashing into `prod` settings when `DEBUG` is unset.

**Reliability & Performance Notes / Evidence:** `<summary or "None">`

---

## 3. Test Pyramid (Verification Coverage)

- [ ] **Layer 1 — Unit (`test_services.py`):** `<passed>/<total>` passed (pure logic, strict parsers, encryption, path containment).
- [ ] **Layer 2 — Integration (`test_api.py`, `test_views.py`, `test_tasks.py`):** `<passed>/<total>` passed (RBAC matrix 401/403/200, `DEBUG=True` auth lock, no auto-enrollment, page-2 pagination, query counts, `django_capture_on_commit_callbacks`).
- [ ] **Layer 3 — E2E / Smoke:** `<passed>/<total or "N/A">` passed.
- [ ] **Full Isolated Suite (`env -u DEBUG -u DJANGO_SETTINGS_MODULE pytest`):** `<total-passed>` passed, `<failed>` failed, `<skipped>` skipped.

---

## 4. Clean as You Code (Release Gate)

| Gate | Command | Result | Details |
| :--- | :--- | :--- | :--- |
| Lint & Security Static Check | `ruff check .` (`E`, `F`, `DJ`, `S`) | `<PASS / FAIL>` | `<0 errors / details>` |
| Django Deployment Check | `python manage.py check --deploy --fail-level WARNING` | `<PASS / FAIL>` | `<0 issues / dev-only warnings noted>` |
| Dependency Vulnerability Audit | `pip-audit --strict` | `<PASS / FAIL>` | `<0 vulnerabilities>` |
| Isolated Test Suite | `pytest` (no `DEBUG` / `.env`) | `<PASS / FAIL>` | `<N passed>` |

---

## Final Determination

- **Status:** `CERTIFIED: PASS` | `REJECTED: FAIL`
- **Commit SHA:** `<commit-sha>`
- **Date (UTC):** `<YYYY-MM-DD>`
- **Blocking Findings (if `REJECTED: FAIL`):** `<list HIGH/MEDIUM findings or "None">`
