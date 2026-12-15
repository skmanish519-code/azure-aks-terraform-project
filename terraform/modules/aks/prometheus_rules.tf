# Prometheus alert rules evaluated by Azure Monitor managed Prometheus.
# Kept in its own file: the rule block uses a "for" argument that some HCL
# parsers used by scanners cannot read (see .checkov.yaml skip-path).
resource "azurerm_monitor_alert_prometheus_rule_group" "workload" {
  name                = "prg-${var.name_prefix}-workload"
  location            = var.location
  resource_group_name = var.resource_group_name
  cluster_name        = azurerm_kubernetes_cluster.this.name
  rule_group_enabled  = true
  interval            = "PT1M"
  scopes              = [azurerm_monitor_workspace.prometheus.id, azurerm_kubernetes_cluster.this.id]
  tags                = var.tags

  rule {
    alert      = "KubePodCrashLooping"
    enabled    = true
    expression = "max_over_time(kube_pod_container_status_waiting_reason{reason=\"CrashLoopBackOff\"}[5m]) >= 1"
    for        = "PT15M"
    severity   = 2

    annotations = {
      description = "Pod {{ $labels.namespace }}/{{ $labels.pod }} is crash looping."
    }

    dynamic "action" {
      for_each = var.action_group_id == null ? [] : [var.action_group_id]
      content {
        action_group_id = action.value
      }
    }

    alert_resolution {
      auto_resolved   = true
      time_to_resolve = "PT10M"
    }
  }

  rule {
    alert      = "HpaAtMaxReplicas"
    enabled    = true
    expression = "kube_horizontalpodautoscaler_status_current_replicas == kube_horizontalpodautoscaler_spec_max_replicas"
    for        = "PT15M"
    severity   = 3

    annotations = {
      description = "HPA {{ $labels.namespace }}/{{ $labels.horizontalpodautoscaler }} has been at its maximum replica count for 15 minutes."
    }

    dynamic "action" {
      for_each = var.action_group_id == null ? [] : [var.action_group_id]
      content {
        action_group_id = action.value
      }
    }

    alert_resolution {
      auto_resolved   = true
      time_to_resolve = "PT10M"
    }
  }
}
