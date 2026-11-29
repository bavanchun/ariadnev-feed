---
title: "Production cutover and owner approvals"
status: todo
---

# Production cutover and owner approvals

## Owner-only actions after coordinator approval

- Provide a reviewed host snapshot using `sudo nft list ruleset`, `sudo iptables-save`, and `sudo ip6tables-save` as applicable. Share only the relevant sanitized hook and feed policy findings. For an approved, reviewed feed-only persistence unit installed as `/etc/systemd/system/ariadnev-feed-egress.service`, planned commands are `sudo install -m 0644 /home/vchun/srv/ariadnev-feed/host-policy/ariadnev-feed-egress.service /etc/systemd/system/ariadnev-feed-egress.service`, `sudo systemctl daemon-reload`, and `sudo systemctl enable --now ariadnev-feed-egress.service`. Stage the reviewed unit and rule files in the feed-owned host-policy directory before enabling, independent of the current release symlink. Roll back with `sudo systemctl disable --now ariadnev-feed-egress.service` after stopping feed traffic. Its verified ExecStop removes only its own rules. Review final commands against the rehearsal before requesting approval. ASUS already reports linger enabled for `vchun`.
- Use the production ak vault on ASUS as decided by the owner on 2026-11-29. Processes under the owner’s ASUS user can read stored secrets on the shared host. Obtain separate approval before provisioning. Owner enters provider material and approves named grants. The approved provisioning operator generates fresh passwords, connection strings and PFX pairs directly into the vault with environment `production`. Verify name/metadata only. Use non-echoing stdin or the reviewed credential channel, without secret values in argv, reports, dotenvs or plaintext files. Rehearse the current ak version's approved secret delivery before use. Review any existing script that materializes temporary certificate or secret values against the brief and correct it before running.
- In Cloudflare, owner reviews existing feed DNS and tunnel configuration, creates a remotely managed `ariadnev-feed-asus` tunnel and supplies its new token via the vault. Record the old DNS target and rule settings for rollback. Keep the existing hostname, verify its cache bypass, redirect and TLS settings, and authorize the exact DNS cutover independently of connector startup. [Cloudflare tunnel DNS](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/routing-to-tunnel/dns/)
- In GitHub, owner verifies dedicated production OAuth App `AriadnevFeed`, homepage `https://feed.ariadnev.com` and callback `https://feed-api.ariadnev.com/v1/connect/github/callback`. Approve the credential handoff or rotation and verify account 2FA. Owner updates the Workers `WEB_CLIENT_SECRET` to match its API counterpart and confirms issuer `https://feed-api.ariadnev.com/v1/` and BFF callback `https://feed.ariadnev.com/auth/callback`. Coordinate obsolete-session handling so users can sign in again.
- Approve secrets and certificates, Cloudflare or GitHub OAuth writes, systemd installation/enabling, private production startup, tunnel startup and cutover individually. Approve marking any PR ready and each merge under project rules. Arrange the reboot window and console access for LUKS.

## Vault reference ownership

Prefix each suffix below with `ARIADNEV_PROD_`. The canonical list is the deployment bundle's `secret-refs.txt`.

| Creator | Suffixes |
|---|---|
| Approved provisioning operator | `POSTGRES_SUPERUSER_PASSWORD`, `POSTGRES_APP_PASSWORD`, `PLATFORM_CONNECTION_STRING`, `RABBITMQ_PASSWORD`, `BROKER_CONNECTION_STRING`, `VALKEY_PASSWORD`, `VALKEY_CONNECTION_STRING` |
| Owner and approved operator coordinating API and Workers | `WEB_CLIENT_SECRET` |
| Approved certificate operator | `IDENTITY_SIGNING_PFX`, `IDENTITY_SIGNING_PFX_PASSWORD`, `IDENTITY_ENCRYPTION_PFX`, `IDENTITY_ENCRYPTION_PFX_PASSWORD`, `DATA_PROTECTION_PFX`, `DATA_PROTECTION_PFX_PASSWORD`. For later rotation only, each PFX kind has optional `_PREVIOUS` and `_PREVIOUS_PASSWORD` refs. |
| Owner in provider consoles | `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET`, `CLOUDFLARE_TUNNEL_TOKEN` |

## Execution and verification

1. Confirm isolation and runtime root, deploy the reviewed tag privately, create a fresh named PostgreSQL volume and non-superuser app role. After initialization take and verify a baseline dump before the first EF migration. The existing first-deploy path skips that backup when no volume exists, so implement and rehearse the ordered bootstrap before cutover. Use no HP archive or account import.
2. Apply migrations and verify all four schema histories, private readiness, healthy services and actual feed refill from approved sources. Take and verify the first post-migration ASUS dump. Review the user-unit installer since it starts private services and may enable the connector based on state. Keep connector gated on explicit approval and verified firewall readiness.
3. With approvals, bring up the connector, verify registration and route only `feed-api.ariadnev.com` to `http://api:8080`. Update existing proxied CNAME in place to the ASUS tunnel target. Verify HTTPS from outside ASUS, health 200, issuer discovery, feed results, BFF sign-in, current user and sign-out with an authorized test account. Check private readiness/admin/DB/telemetry are inaccessible publicly and repeat Capstone/CI baseline checks. Keep the old tunnel inactive until its later approved retirement.
