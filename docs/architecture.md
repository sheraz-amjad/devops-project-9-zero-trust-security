# Architecture

## Zero-Trust Security Layers

```
┌──────────────────────────────────────────────────────────────┐
│                    Defense in Depth                            │
│                                                                │
│  Layer 1: Admission Control (Kyverno)                         │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ Block: no labels, no limits, privileged, bad registry  │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                                │
│  Layer 2: Network Segmentation (NetworkPolicy)                │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ Default deny all → allow only needed traffic           │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                                │
│  Layer 3: Secrets Management (Vault)                          │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ Dynamic secrets, least-privilege policies, audit log   │  │
│  └────────────────────────────────────────────────────────┘  │
│                                                                │
│  Layer 4: Runtime Detection (Falco)                           │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ Detect: shells, drift, sensitive file access, exfil    │  │
│  └────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────┘
```

## Policy Matrix

| Policy | What it Blocks | Severity |
|--------|---------------|----------|
| require-labels | Pods without app/owner labels | Medium |
| restrict-registries | Images from unapproved registries | High |
| require-resource-limits | Containers without CPU/memory limits | Medium |
| disallow-privileged | Privileged containers, root users, writable rootfs | High |
| default-deny-all | All traffic (baseline) | High |
| allow-backend-ingress | Only frontend/ingress → backend | - |
| allow-backend-to-db | Only backend → postgres:5432 + DNS | - |

## Network Segmentation

```
                    Internet
                       │
                       ▼
              ┌──────────────┐
              │ Ingress NGINX │
              └───────┬──────┘
                      │ :5000 allowed
                      ▼
              ┌──────────────┐
              │  Backend     │◀── Prometheus :5000 (monitoring ns)
              └───────┬──────┘
                      │ :5432 allowed
                      ▼
              ┌──────────────┐
              │  PostgreSQL  │
              └──────────────┘

All other traffic: DENIED (default-deny-all)
```

## Trade-offs

| Decision | Why | Alternative |
|----------|-----|-------------|
| Kyverno over OPA/Gatekeeper | YAML-native, easier to write policies | OPA — more powerful (Rego), steeper learning curve |
| Vault over Sealed Secrets | Dynamic secrets, rotation, audit log | Sealed Secrets — simpler, no server |
| Falco over Tetragon | Mature, good rule library | Tetragon — eBPF-native, faster |
| NetworkPolicy over service mesh | No sidecar overhead, built into K8s | Istio — L7 policies, mTLS, but complex |
