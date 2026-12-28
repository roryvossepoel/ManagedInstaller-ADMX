# Security policy

Managed Installer is a **trust boundary**, not a substitute for application allowlisting. A signed executable that matches a publisher rule may still execute untrusted payloads if its arguments, download sources, plugin folders, or runtime environment can be manipulated.

## Reporting a vulnerability

Do not disclose a vulnerability that could broaden Managed Installer trust or remove unrelated AppLocker rules in a public GitHub issue. Use the repository's private vulnerability reporting feature when available. Include the affected version, selected configuration mode, sanitized reproduction steps, expected behavior, and security impact. Do not send tenant IDs, credentials, signing keys, or sensitive endpoint data.

## Security model

| Risk | Required mitigation or review |
| --- | --- |
| Broad signing scope | Use exact publisher, product, EXE, and a reviewed minimum version; avoid wildcard or general-purpose launchers. |
| Untrusted input to an installer | Check who can control its commands, download sources, caches, update channels, plugins, and install destinations. |
| User-context installer execution | Prefer controlled deployment under appropriate privileged service context. Review any possibility of arbitrary user-controlled writes or execution. |
| Trust chaining | Test child processes, first-run launch behavior, and self-update paths; Managed Installer origin does not automatically cover later independent updates. |
| Existing AppLocker / Intune MI configuration | Identify every Managed Installer rule source before assigning the toolkit; its remediation owns the complete local MI collection. |
| Assumed universal MI tagging | Origin claims are not retroactive and are trusted only on the Windows OS volume. |
| Misinterpreted validation | Script field validation does **not** verify the executable's Authenticode signature or prove that the binary's installer behavior is safe. |
| App Control policy gaps | Deploy and test App Control separately, using option 13 and an audit-first rollout. Explicit deny rules remain authoritative. |

The toolkit intentionally rejects wildcard publisher/product values, file paths used in place of executable names, and a blocklist of high-risk generic interpreters. This is **defense in depth**, not an exhaustive security proof. Adding a product to the example library does not automatically grant trust to any tenant.

## Operational safeguards

1. **Pilot on a representative device** with existing AppLocker and App Control rules before assigning the remediation broadly.
2. **Capture existing policy state** and identify whether Intune's built-in Managed Installer policy or another GPO/MDM source owns the collection.
3. **Verify the signed executable** from its actual delivery channel and review the complete install/update chain, including anything it can execute.
4. **Review origin and enforcement separately.** An origin extended attribute confirms tagging, not that a specific App Control policy will permit execution.
5. **Keep remediation assigned during rule removal.** Withdrawing a configuration profile alone does not guarantee local AppLocker cleanup.
6. **Test for unintended trust expansion** when installations run applications automatically, execute child processes, or handle user-writable locations.

For technical details and platform limitations, see [architecture](docs/architecture.md), [deployment guide](docs/deployment-intune.md), and [Microsoft's Managed Installer security considerations](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer#security-considerations-with-managed-installer).
