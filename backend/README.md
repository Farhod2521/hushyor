# Backend

Hushyor backend — FastAPI + PostgreSQL 16 + Redis 7 (§6).

## Ishlab chiqish (lokal)

```bash
uv sync
uv run uvicorn app.main:app --reload --port 8000
```

Postgres va Redis kerak — `make up` (ildiz papkadan) bilan Docker'da ko'tariladi.

## Testlar

```bash
uv run pytest
uv run ruff check
uv run mypy app
```
