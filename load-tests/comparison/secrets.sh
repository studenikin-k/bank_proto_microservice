# Source once before using Compose. Use independent credentials for this run.
comparison_secret_keys=(
    JWT_SECRET
    REDIS_PASSWORD
    RPC_GATEWAY_AUTH_TOKEN
    RPC_GATEWAY_ACCOUNT_TOKEN
    RPC_GATEWAY_TRANSACTION_TOKEN
    RPC_TRANSACTION_ACCOUNT_TOKEN
)
for comparison_key in "${comparison_secret_keys[@]}"; do
    comparison_value="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
    export "$comparison_key=$comparison_value"
done
unset comparison_key comparison_value

# Preserve effective configuration and container metadata without storing credentials.
redact_comparison_secrets() {
    python3 -c 'import os, sys
data = sys.stdin.read()
for key in sys.argv[1:]:
    data = data.replace(os.environ[key], "<redacted>")
sys.stdout.write(data)' "${comparison_secret_keys[@]}"
}
