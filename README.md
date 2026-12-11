# Zero-Trust Security & Policy-as-Code Platform

A defense-in-depth Kubernetes security platform with four layers: admission control (Kyverno), network segmentation (NetworkPolicy), secrets management (Vault), and runtime threat detection (Falco). Every policy is code, versioned, tested in CI, and enforced automatically.

## Architecture

```
Request → Kyverno (admit/deny) → NetworkPolicy (allow/block traffic)
                                        ↓
                                   Vault (inject secrets)
                                        ↓
                                   Falco (detect anomalies at runtime)
```

## Security Layers

| Layer | Tool | What it Does |
|-------|------|-------------|
| **Admission Control** | Kyverno | Block non-compliant workloads before they run |
| **Network Segmentation** | NetworkPolicy | Default-deny + allow only needed connections |
| **Secrets Management** | HashiCorp Vault | Dynamic secrets, least-privilege, audit trail |
| **Runtime Detection** | Falco | Detect shells, drift, file access, exfiltration |

## Project Structure

```
├── policies/
│   ├── kyverno/
│   │   ├── require-labels.yaml           # Enforce ownership labels
│   │   ├── restrict-registries.yaml      # Allow only trusted registries
│   │   ├── require-resource-limits.yaml  # Enforce CPU/memory limits
│   │   └── disallow-privileged.yaml      # Block privileged, root, writable rootfs
│   └── network-policies/
│       └── default-deny.yaml             # Default deny + explicit allow rules
├── vault/
│   ├── config/vault-config.hcl           # Vault server config
│   └── policies/
│       ├── app-policy.hcl                # Read-only database credentials
│       └── admin-policy.hcl              # Full secrets management
├── falco/
│   ├── rules/custom-rules.yaml           # 5 custom detection rules
│   └── alerts/falco-alerts.yaml          # Alert routing to Alertmanager
├── scripts/
│   └── setup-security.sh                 # One-command lab setup
├── .github/workflows/
│   └── security-ci.yml                   # Validate all policies in CI
└── docs/
    └── architecture.md
```

## Quick Start

```bash
chmod +x scripts/setup-security.sh
./scripts/setup-security.sh
```

## Test Policy Enforcement

```bash
# This should be BLOCKED (no labels, no limits, runs as root):
kubectl run nginx --image=nginx -n taskflow

# This should PASS:
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: compliant-pod
  namespace: taskflow
  labels:
    app: test
    owner: platform-team
spec:
  containers:
    - name: app
      image: ghcr.io/sheraz-amjad/taskflow-backend:latest
      resources:
        limits:
          cpu: 500m
          memory: 512Mi
      securityContext:
        runAsNonRoot: true
        readOnlyRootFilesystem: true
EOF
```

## Falco Detection Rules

| Rule | Detects | Priority |
|------|---------|----------|
| Shell in Container | `bash`/`sh` spawned in running container | WARNING |
| Unauthorized Process | Unexpected process in TaskFlow container | CRITICAL |
| Sensitive File Access | Reading `/etc/shadow`, `/proc/self/environ` | WARNING |
| Unusual Outbound Port | Connections to non-standard ports | NOTICE |
| Container Drift | New executables in writable layer | CRITICAL |

## License

MIT
