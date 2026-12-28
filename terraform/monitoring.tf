provider "helm" {
  kubernetes {
    config_path    = "~/.kube/config"
    config_context = "kind-ai-lab"
  }
}

resource "helm_release" "monitoring" {
  name             = "monitoring"
  namespace        = "monitoring"
  create_namespace = true
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "92.7.0"
  timeout          = 900

  values = [yamlencode({
    # not needed for this stage; saves memory
    alertmanager = { enabled = false }
    prometheus = {
      prometheusSpec = {
        retention = "2d"
        resources = { requests = { memory = "512Mi" } }
      }
    }
  })]
}
