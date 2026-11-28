.PHONY: secrets client test up down logs clean

secrets:
	./scripts/gen-secrets.sh

client:
	./scripts/gen-client.sh

test:
	./scripts/local-test.sh

up:
	docker compose up -d --build

down:
	docker compose down -v

logs:
	docker compose logs -f --tail=100

clean:
	rm -rf dist
