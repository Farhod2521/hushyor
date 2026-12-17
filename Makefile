.PHONY: up down logs migrate revision test lint fmt seed

up:
	docker compose -f infra/docker-compose.yml up -d --build

down:
	docker compose -f infra/docker-compose.yml down

logs:
	docker compose -f infra/docker-compose.yml logs -f api

migrate:
	docker compose -f infra/docker-compose.yml exec api alembic upgrade head

revision:
	docker compose -f infra/docker-compose.yml exec api alembic revision --autogenerate -m "$(m)"

test:
	cd backend && uv run pytest

lint:
	cd backend && uv run ruff check && uv run mypy app

fmt:
	cd backend && uv run ruff check --fix && uv run ruff format

seed:
	docker compose -f infra/docker-compose.yml exec api python -m scripts.seed
