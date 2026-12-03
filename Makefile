.PHONY: init-secrets up-integration rotate-db-passwords proto build test test-integration up up-lb down reset logs reconcile smoke capacity

.DEFAULT_GOAL := proto
PROTO_DIR = proto

init-secrets:
	python3 scripts/init-secrets.py

INTEGRATION_COMPOSE = docker compose -f docker-compose.yml -f docker-compose.integration.yml

proto:
	protoc --proto_path=$(PROTO_DIR) \
		--go_out=$(PROTO_DIR) --go_opt=paths=source_relative \
		--go-grpc_out=$(PROTO_DIR) --go-grpc_opt=paths=source_relative \
		$(PROTO_DIR)/auth/*.proto \
		$(PROTO_DIR)/account/*.proto \
		$(PROTO_DIR)/transaction/*.proto

build:
	go build ./...

# Юнит-тесты (без БД).
test:
	go test -race ./...

# Тесты создают временные схемы. Явные DSN из окружения тоже поддерживаются.
test-integration:
	@set -e; \
	account_url="$${ACCOUNT_TEST_DATABASE_URL:-}"; tx_url="$${TX_TEST_DATABASE_URL:-}"; \
	if [ -z "$$account_url" ]; then \
		password="$$(docker compose exec -T postgres_accounts printenv POSTGRES_PASSWORD)"; \
		account_url="postgres://account_user:$$password@127.0.0.1:5432/account_db?sslmode=disable"; \
	fi; \
	if [ -z "$$tx_url" ]; then \
		password="$$(docker compose exec -T postgres_transactions printenv POSTGRES_PASSWORD)"; \
		tx_url="postgres://tx_user:$$password@127.0.0.1:5433/tx_db?sslmode=disable"; \
	fi; \
	ACCOUNT_TEST_DATABASE_URL="$$account_url" TX_TEST_DATABASE_URL="$$tx_url" go test -race -count=1 ./...

# Публикация двух тестовых БД только на loopback, по явному запросу.
up-integration:
	$(INTEGRATION_COMPOSE) up -d --build --wait

# Обновить пароли в уже созданных томах. Сначала поднять только PostgreSQL.
rotate-db-passwords:
	bash scripts/rotate-db-passwords.sh

# Стенд с одной репликой шлюза.
up:
	docker compose up -d --build --wait

# Стенд с четырьмя репликами шлюза за nginx.
up-lb:
	GATEWAY_EXTRA_REPLICAS=3 docker compose up -d --build --wait

down:
	docker compose down

# Удалить данные всех БД и поднять стенд заново.
reset:
	docker compose down -v
	docker compose up -d --build --wait

logs:
	docker compose logs -f --tail=100

# Сверка БД счетов и БД транзакций.
reconcile:
	docker compose run --rm --no-deps reconcile

smoke:
	k6 run load-tests/scenarios/smoke-test.js

# Поиск точки насыщения, пример: make capacity WORKLOAD=transfer LABEL=micro-1gw
capacity:
	./load-tests/run-capacity.sh
