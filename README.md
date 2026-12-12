# agent-standards

Global Antigravity engineering rules and reusable skills aligned with:
- **OWASP ASVS Level 1** (Fail-closed auth, RBAC, IDOR, safe parsing, pinned dependencies)
- **ISO/IEC 25010** (Celery `transaction.on_commit`, pagination, query aggregation, caching, settings isolation)
- **Test Pyramid** (`test_services.py`, `test_api.py`, `test_views.py`, `test_tasks.py`, E2E smoke)
- **Clean as You Code** (`ruff`, `manage.py check --deploy`, isolated `pytest`, `pip-audit`)

## Layout

```text
agent-standards/
├── GEMINI.md                               # Global Antigravity rules
├── skills/
│   ├── django-pre-qa-auditor/SKILL.md      # Pre-QA diff & security/perf auditor
│   └── django-test-enforcer/SKILL.md       # Pytest Test Pyramid enforcer
└── install.sh                              # Symlink rules & skills into ~/.gemini/config
```

## Setup on Any Machine

```bash
git clone https://github.com/Mehdishahnazari/agent-standards.git ~/agent-standards
cd ~/agent-standards
./install.sh
```

`install.sh` backs up any existing non-symlink files before symlinking `GEMINI.md` to `~/.gemini/config/GEMINI.md` and each skill into `~/.gemini/config/skills/`. Set `ANTIGRAVITY_CONFIG_DIR` to override the target directory if needed.
