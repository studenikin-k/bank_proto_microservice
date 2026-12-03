#!/usr/bin/env python3
"""Create missing local Compose credentials without changing existing entries."""

import fcntl
import os
import re
import secrets
from pathlib import Path

KEYS = (
    "JWT_SECRET",
    "AUTH_DB_PASSWORD",
    "ACCOUNT_DB_PASSWORD",
    "TX_DB_PASSWORD",
    "REDIS_PASSWORD",
    "RPC_GATEWAY_AUTH_TOKEN",
    "RPC_GATEWAY_ACCOUNT_TOKEN",
    "RPC_GATEWAY_TRANSACTION_TOKEN",
    "RPC_TRANSACTION_ACCOUNT_TOKEN",
)

path = Path(__file__).resolve().parents[1] / ".env"
os.umask(0o077)
fd = os.open(path, os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
with os.fdopen(fd, "r+", encoding="utf-8") as env:
    fcntl.flock(env, fcntl.LOCK_EX)
    os.fchmod(env.fileno(), 0o600)
    existing = env.read()
    present = set(re.findall(r"^\s*(?:export\s+)?([A-Za-z_][A-Za-z_0-9]*)\s*=", existing, re.M))
    missing = [key for key in KEYS if key not in present]
    if missing:
        if existing and not existing.endswith("\n"):
            env.write("\n")
        for key in missing:
            env.write(f"{key}={secrets.token_hex(32)}\n")
    print(f".env: добавлено секретов: {len(missing)}")
