.PHONY: help build-images bootstrap-secrets validate-cluster deploy-baseline kustomize-build

REGISTRY ?= localhost:5001/
BACKEND_TAG ?= latest
FRONTEND_TAG ?= latest
PUSH ?= false

help:
	@echo "Kubernetes SRE Playground"
	@echo ""
	@echo "Targets:"
	@echo "  build-images        Build frontend and backend container images"
	@echo "  bootstrap-secrets   Apply secrets to the cluster"
	@echo "  validate-cluster    Verify kubeadm cluster prerequisites"
	@echo "  deploy-baseline     Restore healthy application state"
	@echo "  kustomize-build     Validate all Kustomize overlays compile"
	@echo "  compose-up          Run app locally with docker compose"

build-images:
	REGISTRY=$(REGISTRY) BACKEND_TAG=$(BACKEND_TAG) FRONTEND_TAG=$(FRONTEND_TAG) PUSH=$(PUSH) ./scripts/build-images.sh

bootstrap-secrets:
	./scripts/bootstrap-secrets.sh

validate-cluster:
	./scripts/validate-cluster.sh

deploy-baseline:
	./scripts/deploy-baseline.sh

kustomize-build:
	kubectl kustomize manifests/base >/dev/null
	kubectl kustomize clusters/kubeadm/apps >/dev/null
	kubectl kustomize infrastructure >/dev/null
	kubectl kustomize clusters/kubeadm >/dev/null
	@echo "All Kustomize overlays compile successfully."

compose-up:
	docker compose up --build
