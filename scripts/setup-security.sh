#!/usr/bin/env bash
set -euo pipefail

echo "==> Creating Kind cluster..."
kind create cluster --name security-lab --config - <<'YAML'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
  - role: worker
  - role: worker
YAML

echo "==> Installing Kyverno..."
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm install kyverno kyverno/kyverno -n kyverno --create-namespace --wait

echo "==> Applying Kyverno policies..."
kubectl apply -f policies/kyverno/

echo "==> Installing Vault..."
helm repo add hashicorp https://helm.releases.hashicorp.com
helm install vault hashicorp/vault -n vault --create-namespace \
    --set "server.dev.enabled=true" --wait

echo "==> Configuring Vault..."
kubectl exec -n vault vault-0 -- vault secrets enable -path=secret kv-v2 2>/dev/null || true
kubectl exec -n vault vault-0 -- vault kv put secret/taskflow/database \
    username=taskflow password=changeme host=postgres.taskflow.svc
kubectl cp vault/policies/app-policy.hcl vault/vault-0:/tmp/app-policy.hcl
kubectl exec -n vault vault-0 -- vault policy write taskflow-app /tmp/app-policy.hcl

echo "==> Installing Falco..."
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm install falco falcosecurity/falco -n falco --create-namespace \
    --set driver.kind=modern_ebpf --wait

echo "==> Applying custom Falco rules..."
kubectl create configmap falco-custom-rules -n falco \
    --from-file=custom-rules.yaml=falco/rules/custom-rules.yaml \
    --dry-run=client -o yaml | kubectl apply -f -

echo "==> Creating test namespace..."
kubectl create namespace taskflow
kubectl apply -f policies/network-policies/

echo ""
echo "==> Setup complete!"
echo "    Kyverno:  kubectl get clusterpolicy"
echo "    Vault:    kubectl port-forward svc/vault -n vault 8200:8200"
echo "    Falco:    kubectl logs -n falco -l app.kubernetes.io/name=falco -f"
echo ""
echo "==> Test a policy violation:"
echo "    kubectl run test --image=nginx -n taskflow"
echo "    (Should be blocked: missing labels, resource limits, non-root)"
