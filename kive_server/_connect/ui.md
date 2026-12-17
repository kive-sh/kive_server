### URL

```text
https://{{endpoint}}/
```

### API

```bash
curl -k -H "Authorization: Bearer $KIVE_SERVE_TOKEN" \
  https://{{endpoint}}/api/buckets
```

Reveal the token from the control host:

```bash
kive cat kv get --reveal secrets/job/kive_server serve_token
```
