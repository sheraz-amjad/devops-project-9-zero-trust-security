# TaskFlow application secrets policy
# Grants read-only access to database credentials and API keys

path "secret/data/taskflow/database" {
  capabilities = ["read"]
}

path "secret/data/taskflow/api-keys" {
  capabilities = ["read"]
}

path "secret/metadata/taskflow/*" {
  capabilities = ["list"]
}

# Deny everything else
path "secret/*" {
  capabilities = ["deny"]
}

# Allow token self-lookup
path "auth/token/lookup-self" {
  capabilities = ["read"]
}
