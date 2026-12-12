---
name: django-test-enforcer
description: >-
  Enforces pytest standards for Django/DRF/Celery repositories structured around
  the Test Pyramid (unit, integration, E2E) and Clean as You Code: service unit
  tests, parametrized RBAC matrices, pagination boundaries, query-count locks,
  Celery on_commit verification, and isolated execution without DEBUG or .env.
---

# Django Test Enforcer

Enforce clean, isolated, standards-compliant `pytest` coverage across Django/DRF/Celery repositories using the **Test Pyramid** and **Clean as You Code** principles.

## Test Pyramid Structure

Place tests inside `apps/<app>/tests/` (or `tests/`) separated by layer:

### Layer 1 — Unit (`test_services.py`)
- Test pure domain logic, validators, encryption, path containment, settings isolation, and strict `json.loads` parsers with **no HTTP layer**.
- Include negative tests verifying malformed/crafted inputs (e.g., Python literals instead of JSON, path traversal) raise controlled validation errors.

### Layer 2 — Integration (`test_api.py`, `test_views.py`, `test_tasks.py`)
- **`test_api.py` (DRF Endpoints):**
  - Use `@pytest.mark.parametrize` RBAC matrices covering `401`, `403`, `200`/`201`/`202`, and `400` across unauthenticated, cross-tenant, read-only, and authorized callers.
  - Test `@override_settings(DEBUG=True)` to confirm authentication/permissions are never bypassed in debug mode.
  - Test that unassigned users without tenant membership are never auto-enrolled into a default tenant/role and receive `403` / empty results.
- **`test_views.py` (Django Template Views):**
  - Test pagination boundaries by creating `page_size + 5` records, requesting `?page=2`, and verifying search/filters match older records beyond page 1.
  - Lock dashboard/summary query counts with `django_assert_num_queries(...)` to prevent `.count()` regressions or N+1 queries.
  - Verify expensive actions return `403` for read-only roles and sensitive metadata (paths, bucket names) is masked for non-admins.
- **`test_tasks.py` & Task-Dispatching Views:**
  - Verify Celery `.delay()`/`.apply_async()` calls using `django_capture_on_commit_callbacks(execute=True)` (or `captureOnCommitCallbacks(execute=True)` in `TestCase`), confirming tasks dispatch on commit and do **not** dispatch on rollback.

### Layer 3 — E2E / Smoke
- Keep end-to-end tests minimal and focused on critical multi-step flows (e.g., multi-step wizards, async pipelines, deterministic artifact caching).

## Clean as You Code Execution Gate

- Run all new and existing tests in an isolated environment without `DEBUG` or `.env` assumptions (`env -u DEBUG -u DJANGO_SETTINGS_MODULE pytest`).
- Ensure `ruff check .` passes (allowing test-specific ignores such as `S101` only inside `tests/`).
