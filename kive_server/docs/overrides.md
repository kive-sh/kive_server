# Variable overrides

This job has **no WASM hooks**. API access uses the `serve_token` secret and manifest `health_check`.

## Secrets and health (not hooks)

| Mechanism | Behavior |
|-----------|----------|
| `secrets { serve_token { … memory(true) } }` | Bearer token for UI and API |
| Liveness | systemd unit active |
| Readiness | HTTPS `GET /` → 200 |

Retrieve token:

```bash
kive cat kv get --reveal secrets/job/kive_server serve_token
```

## Job block

```text
job kive_server {
  memory("512 mb");
  cpu("1200 mhz");
  role("controller");
}
```

## Keys

| Key | Default | Constraint | Effect |
|-----|---------|------------|--------|
| `memory` / `cpu` | — | manifest bounds | Server cgroup |
| `role` | `controller` | exactly **one** allocation | Single HTTPS controller |

After edits: `kive build && kive deploy --jobs kive_server`.

## Bucket-wide

`image_registry`.