# AI Platform Lab: Autoscaling LLM Inference

A local, free platform that runs a small language model on Kubernetes, monitors it and adds a second replica under load.

## Architecture

```mermaid
flowchart LR
  K6[k6 load test] --> SVC[ollama Service] --> O[Ollama pods, 1 to 2]
  O --- V[(Model volume)]
  P[Prometheus] -- container CPU --> O
  G[Grafana] --> P
  KEDA -- queries --> P
  KEDA -- scales --> O
```

## Stack

| Area | Tool |
|---|---|
| Cluster | kind on Docker Desktop with WSL2 Ubuntu |
| Infrastructure as code | Terraform (Kubernetes and Helm providers) |
| Model serving | Ollama with llama3.2:1b |
| Monitoring | Prometheus and Grafana |
| Autoscaling | KEDA |
| Load testing | k6 |

## Repository layout

```
kind.yaml             cluster definition
terraform/            Ollama, monitoring and KEDA
scaledobject.yaml     scaling rule
load-test.js          k6 script
```

## Deploy

Needs Docker, kind, kubectl and Terraform.

```bash
kind create cluster --config kind.yaml
cd terraform && terraform init && terraform apply && cd ..
kubectl -n ai rollout status deploy/ollama --timeout=10m
kubectl -n ai exec deploy/ollama -- ollama pull llama3.2:1b
kubectl apply -f scaledobject.yaml
```

## Monitor

```bash
kubectl -n monitoring get secret monitoring-grafana -o jsonpath="{.data.admin-password}" | base64 -d; echo
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
```

Open http://localhost:3000, sign in as `admin`, then open **Kubernetes / Compute Resources / Namespace (Pods)** with namespace `ai`.

## Load test

The test runs inside the cluster so requests can reach every replica.

```bash
kubectl -n ai run k6 --image=grafana/k6:1.3.0 --restart=Never --command -- sleep 3600
kubectl -n ai wait --for=condition=Ready pod/k6 --timeout=2m
sed 's#localhost:11434#ollama:11434#' load-test.js |
  kubectl -n ai exec -i k6 -- k6 run --no-connection-reuse -
kubectl -n ai delete pod k6
```

Watch scaling with `kubectl -n ai get hpa -w`.

## How scaling works

KEDA queries Prometheus for the CPU cores used by the Ollama containers and targets an average of 2 cores per pod, with 1 to 2 replicas. Scale-down waits 120 seconds to avoid flapping.

## Result

Under a k6 ramp of up to 5 virtual users, a second Ollama pod was added.

## Lessons learned

- A port-forward to a Service sends traffic to one pod, so load tests must run inside the cluster.
- Terraform needs `ignore_changes` on replicas, or it undoes the autoscaler.
- KEDA must be installed before a `ScaledObject` can be applied.

## Limitations

- Single node: both pods share the same CPUs, so a second replica does not imply more throughput.
- No before-and-after performance comparison has been measured.
- CPU is a stand-in signal; request queue depth would be a better trigger.
- Local lab only: the Ollama API has no authentication here.

## Clean up

```bash
kind delete cluster --name ai-lab
rm -f terraform/terraform.tfstate*
```
