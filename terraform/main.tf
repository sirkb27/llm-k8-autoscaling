terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35"
    }
        helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "kind-ai-lab"
}

variable "ollama_image" {
  default = "ollama/ollama:0.40.22"
}

resource "kubernetes_namespace_v1" "ai" {
  metadata {
    name = "ai"
  }
}

resource "kubernetes_persistent_volume_claim_v1" "models" {
  metadata {
    name      = "ollama-models"
    namespace = kubernetes_namespace_v1.ai.metadata[0].name
  }
  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = { storage = "10Gi" }
    }
  }
  # kind binds the volume only once a pod uses it
  wait_until_bound = false
}

resource "kubernetes_deployment_v1" "ollama" {
  metadata {
    name      = "ollama"
    namespace = kubernetes_namespace_v1.ai.metadata[0].name
  }
    lifecycle {
    ignore_changes = [spec[0].replicas]
  }
  spec {
    replicas = 1
    strategy {
      type = "Recreate"
    }
    selector {
      match_labels = { app = "ollama" }
    }
    template {
      metadata {
        labels = { app = "ollama" }
      }
      spec {
        container {
          name  = "ollama"
          image = var.ollama_image
          port {
            container_port = 11434
          }
          resources {
            requests = { cpu = "1", memory = "2Gi" }
            limits   = { cpu = "4", memory = "4Gi" }
          }
          readiness_probe {
            http_get {
              path = "/"
              port = 11434
            }
          }
          volume_mount {
            name       = "models"
            mount_path = "/root/.ollama"
          }
        }
        volume {
          name = "models"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.models.metadata[0].name
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "ollama" {
  metadata {
    name      = "ollama"
    namespace = kubernetes_namespace_v1.ai.metadata[0].name
  }
  spec {
    selector = { app = "ollama" }
    port {
      port        = 11434
      target_port = 11434
    }
  }
}
