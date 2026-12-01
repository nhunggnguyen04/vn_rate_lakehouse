# Tác giả: Nguyễn Hồng Nhung
.PHONY: install lint test build plan apply backfill chat eval

PY ?= python3
VENV ?= .venv

install:
	$(PY) -m venv $(VENV)
	$(VENV)/bin/pip install -U pip
	$(VENV)/bin/pip install -e ".[dev,chatbot]"

lint:
	ruff check .

test: lint
	pytest

build:
	bash scripts/build_lambda.sh

plan:
	cd infra && terraform init && terraform plan

apply:
	cd infra && terraform apply

backfill:
	$(PY) scripts/backfill.py --from $(FROM) --to $(TO)

chat:
	streamlit run chatbot/app.py

eval:
	$(PY) chatbot/eval/run_eval.py
