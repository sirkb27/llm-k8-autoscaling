# AI Platform Lab

## Stage 1: Ollama on a local cluster

Needs Docker, kind, kubectl and Terraform (or OpenTofu: use `tofu` in place of `terraform`).

```bash
kind create cluster --config kind.yaml
cd terraform
terraform init
terraform apply
kubectl -n ai rollout status deploy/ollama --timeout=10m
kubectl -n ai exec deploy/ollama -- ollama pull llama3.2:1b
kubectl -n ai port-forward svc/ollama 11434:11434
```

In a second terminal:

```bash
curl http://localhost:11434/api/generate \
  -d '{"model":"llama3.2:1b","prompt":"What is a Kubernetes pod?","stream":false}'
```

Done when the curl command returns an answer.

Clean up: `terraform destroy`, then `kind delete cluster --name ai-lab`.

## Roadmap
1. Ollama on Kubernetes with Terraform
2. Prometheus and Grafana metrics
3. Load test with k6
4. Autoscaling with KEDA
