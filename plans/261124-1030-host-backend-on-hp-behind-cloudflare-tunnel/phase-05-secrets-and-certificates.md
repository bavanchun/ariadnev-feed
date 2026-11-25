---
phase: 5
title: "Phase 5: Secrets and certificates"
status: completed
priority: P1
effort: 1d
dependencies: [4]
repo: backend
branch: feature/file-secrets-and-certificate-rollover
pr_title: "feat(identity): load secrets from files and roll certificates over"
---

# Phase 5: Secrets and certificates

## Overview

Three changes. Both hosts read secrets from a key-per-file directory. OpenIddict signing and encryption certificates and a new Data Protection certificate load from base64 PKCS#12 values, each as a current entry plus an optional previous one. The Data Protection key ring is encrypted, and previous Data Protection certificates remain usable for decryption only. This makes certificate rotation possible without breaking sign-in, which ADR 0027 asks for before production traffic (F9).

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{security,testing}.md`, ADR 0027 section 6, `reports/red-team-review.md` F9.
- Code: `src/AriadnevFeed.Api/Identity/{IdentityOptions,IdentityServiceExtensions}.cs` (`ApplyCredentials` loads one PKCS#12 from `Path` per kind; the startup guard requires both paths outside Development), `src/AriadnevFeed.Infrastructure/Identity/IdentityServices.cs` (`AddDataProtection().PersistKeysToDbContext`, no key encryption).
- Entry condition: the owner has answered **Q16** (certificate lifetime and rotation; recommended 730 days with a tested rollover and an expiry alarm).
- OpenIddict signs with the first valid signing credential, publishes every registered signing key in JWKS, and decrypts with any registered encryption credential. It refuses to start when no registered signing or encryption certificate is currently valid.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (key-per-file configuration provider and whether it ships in `Microsoft.AspNetCore.App`; `ProtectKeysWithCertificate`, `UnprotectKeysWithAnyCertificate`; `X509CertificateLoader.LoadPkcs12`; OpenIddict credential lists), `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. **Secrets from files.** New setting `SecretsDirectory` (an environment variable). When it is set, both hosts add a key-per-file source for it **last**, so it overrides other sources. `__` in a file name maps to `:`. A missing directory fails start-up. If the provider is not in the shared framework, add the `10.0.15` package through Central Package Management and pass `check-licences.sh`.
2. **Certificate lists.** Replace the single `Identity:SigningCertificate` and `Identity:EncryptionCertificate` with the lists `Identity:SigningCertificates` and `Identity:EncryptionCertificates`. Entry `0` is current and entry `1` is optional and previous. Each entry has `Path` or `Pkcs12Base64`, plus `Password`. Keep the old single keys working as entry `0` so existing configuration still starts. `ApplyCredentials` registers every entry, current first.
3. **Data Protection certificates.** New list `Identity:DataProtectionCertificates`, required outside Development. Entry `0` protects new keys (`ProtectKeysWithCertificate`). Every entry, including the previous one, is registered for unprotection only (`UnprotectKeysWithAnyCertificate`). Development is unchanged.
4. **Startup guard outside Development:**
   - at least one signing, one encryption and one Data Protection certificate is configured;
   - each current certificate is within its validity period;
   - invalid base64 or a wrong password fails start-up without echoing the value.
5. **No other identity change:** lifetimes, endpoints, cookies and the stand-in are untouched.
6. README "Production configuration": the new keys (names only) and the rollover order:
   1. add the new certificate as previous;
   2. swap it to current;
   3. remove the old one after the refresh-token lifetime (14 days) for encryption, and after the ID-token lifetime plus JWKS caching for signing.

   Vietnamese copy.

## Files owned (backend)

`src/AriadnevFeed.Api/Identity/{IdentityOptions,IdentityServiceExtensions}.cs`, `src/AriadnevFeed.Infrastructure/Identity/IdentityServices.cs` (key protection only), `src/AriadnevFeed.ServiceDefaults/**` (the key-per-file source only), `Directory.Packages.props` and lock files (only if needed), new `tests/AriadnevFeed.Api.IntegrationTests/Hosting/SecretsAndCertificatesTests.cs` (or a folder), README section "Production configuration" and `docs/vi/_root/README.md`.

## Tests

Certificates are generated at test run time and never committed.

| Test (Production factory, Testcontainers Postgres) | Proves |
|---|---|
| A key-per-file directory supplies `ConnectionStrings__platform` and `Identity__Clients__Web__ClientSecret`; a missing directory fails start-up | File secrets |
| Signing, encryption and Data Protection certificates from base64 start the host; a wrong password fails, and the message contains no secret | Loading |
| A Data Protection key row written in Production holds an encrypted key element, never plaintext | Encrypted key ring |
| Rollover: tokens and a protected payload created with certificate A still validate and decrypt after the configuration becomes [B current, A previous]; new keys are protected with B; JWKS lists both signing keys | Rotation without breaking sign-in |
| After A is removed, a payload protected only by A fails as expected | The previous entry is what keeps old data readable |
| Startup guard: no Data Protection certificate, or an expired current certificate, fails start-up | Guard |
| The old single-certificate keys still start the host | Compatibility |

## Implementation steps

1. Worktree, branch `feature/file-secrets-and-certificate-rollover`.
2. Tests first, then requirements 1–4.
3. README and translation, `ak-security` (secret handling, error messages), `ak-code-review`, hand-off.

## Roles and hand-off

As in phase 4.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.Ingestion.IntegrationTests
bash tools/check-packages.sh && bash tools/check-licences.sh
git diff --exit-code -- api/openapi/v1.json
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| Source ordering lets an environment variable override a secret file by surprise | Added last; documented; tested |
| A rollover removes the encryption certificate too early | The README order and the phase 8 rehearsal |

## Rollback

Revert the squash commit. No migration.
