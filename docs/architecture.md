# Architecture and trust boundaries

The Managed Installer Toolkit controls the **AppLocker Managed Installer configuration** used by App Control for Business. It does **not** create, edit, or deploy an App Control for Business policy. Those two layers must be deliberately configured and tested together.

## Configuration and enforcement

```mermaid
flowchart TB
    LIB["Example library<br/>manually verified metadata"] -. "manual copy only" .-> P
    LIB -. "manual copy only" .-> J

    subgraph ADMIN["Configuration selected by the administrator"]
      P["Policy mode<br/>Intune ADMX: slots 01–20"]
      R["HKLM Software Policies<br/>ManagedInstallers Rules"]
      J["Embedded mode<br/>JSON in detection and remediation"]
      P --> R
    end

    subgraph CLIENT["Windows endpoint — SYSTEM context"]
      V["Read one mode + validate desired rules"]
      D["Detect effective AppLocker state"]
      Q{"Compliant?"}
      M["Remediate: remove stale local MI rules<br/>and apply enabled slots"]
      AL["AppLocker ManagedInstaller collection"]
      V --> D --> Q
      Q -->|Yes| OK["Exit 0 · no changes"]
      Q -->|No| M --> AL
    end

    R --> V
    J --> V

    subgraph PLATFORM["Windows and App Control — separate platform behavior"]
      TRACK["Track processes matching MI rules"]
      CLAIM["Origin claims on eligible new files<br/>on the OS volume"]
      AC["Separately deployed App Control policy<br/>option 13"]
      CI["Code Integrity evaluation<br/>origin + other policy rules"]
      TRACK --> CLAIM --> CI
      AC --> CI
    end

    AL --> TRACK
```

The library is a **manual reference**, not a runtime feed. Endpoints do not contact GitHub to load publisher data. Source mode selection is explicit: `Policy` and `Embedded` never silently fall back to each other.

## What each component owns

| Component | Owned by | Responsibility | Not its responsibility |
| --- | --- | --- | --- |
| ADMX + ADML | Intune/GPO configuration administrator | Store rule intent in the machine policy registry | Validate the actual executable or install AppLocker rules |
| Embedded JSON | Script maintainer | Provide alternative local rule intent | Automatically synchronize the two scripts |
| Detection | Intune Remediation | Compare selected intent with local/effective AppLocker state | Apply changes |
| Remediation | Intune Remediation | Reconcile local AppLocker Managed Installer rules and required infrastructure | Edit or deploy App Control policy |
| AppLocker/Windows | Operating system | Track designated installer processes and record origin claims on eligible newly written files | Grant unconditional execution rights |
| App Control for Business | Separately managed policy | Evaluate origin claims **when option 13 is enabled**, alongside the policy's other allow/deny decisions | Retroactively mark old files |

## Configuration contracts

**Policy mode** reads 20 machine-scoped rule slots from:

```text
HKLM\Software\Policies\ManagedInstallers\Rules\01
  Enabled          REG_DWORD (1 / 0)
  Name             REG_SZ
  Publisher        REG_SZ
  Product          REG_SZ
  Binary           REG_SZ
  MinimumVersion   REG_SZ
...
HKLM\Software\Policies\ManagedInstallers\Rules\20
```

Each enabled slot uses a deterministic rule GUID derived from its two-digit slot number. The same slot can be updated without creating a second rule. Disabled or Not configured slots are excluded from desired state; cleanup occurs when the assigned remediation runs.

**Embedded mode** reads the JSON array configured in **both** scripts. Their configuration mode, version, values, and relevant validation logic must agree. The reported normalized fingerprint can help operators compare inputs.

The ADMX does **not** impose executable signature checks. The scripts reject malformed publisher metadata, wildcards, path-style binaries, invalid versions, and selected generic executables; administrators must independently verify the intended signer's identity and installer behavior.

## Reconciliation and ownership

The desired state **owns the entire local Managed Installer collection**. During reconciliation, the toolkit removes *all* existing local Managed Installer rules before applying the enabled rule slots. This includes rules created by other tooling, not only rules originally deployed by this project.

Unrelated rules in other AppLocker collections are intended to remain in place. The toolkit also manages two fixed-ID EXE/DLL infrastructure rules needed for its Managed Installer tracking configuration.

`Set-AppLockerPolicy -Merge` alone cannot delete rules that are omitted from the new fragment. That is why the remediation deliberately cleans local Managed Installer rules before merging the desired collection. Rules supplied by GPO, MDM, or other sources can still appear in the **effective** policy and cause persistent noncompliance.

> [!WARNING]
> **Do not assume coexistence with Intune's built-in Managed Installer policy.** Intune can independently configure the Intune Management Extension as a Managed Installer. That functionality and this toolkit may attempt to own the same effective collection. Verify all existing sources before assignment; do not combine them without an explicit conflict and migration assessment.

For transition details, see [Intune deployment](deployment-intune.md#replacing-an-existing-imported-template) and [detection/remediation semantics](detection-and-remediation.md).

## Runtime trust is conditional

```mermaid
flowchart LR
    INSTALLER["Approved installer process<br/>matches an AppLocker MI rule"] --> WRITE["Creates a new file"]
    WRITE --> OS{"Windows OS volume?"}
    OS -->|Yes| CLAIM["Eligible Managed Installer<br/>origin claim"]
    OS -->|No| OTHER["Requires another applicable<br/>App Control allow rule"]
    CLAIM --> AC{"App Control policy<br/>has option 13?"}
    AC -->|No| OTHER
    AC -->|Yes| DENY{"Explicit deny<br/>or other block?"}
    DENY -->|No| MAY["Origin may authorize execution"]
    DENY -->|Yes| BLOCK["Blocked by explicit deny"]
```

This diagram describes the **origin-based authorization path**, not every App Control decision. An executable can also be allowed or blocked by other applicable policy rules.

Managed Installer is a heuristic trust mechanism, not a blanket signing exemption:

- Only **newly created files** can receive the tracked origin; earlier installations are not retroactively tagged.
- Windows honors these origin claims only on the **Windows OS volume**.
- A broken process chain or a **self-update performed outside the trusted installer process** can break origin-based authorization.
- User-controllable commands, downloads, plugin paths, installer arguments, and automatically launched applications can unintentionally extend trust.
- Managed Installer origin does **not** authorize kernel-mode drivers or override explicit deny rules.

### References

- [Microsoft: Automatically allow apps deployed by a Managed Installer](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer)
- [Microsoft: Managed Installer and ISG technical reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/operations/configure-appcontrol-managed-installer)
- [Microsoft: Configure the Intune Management Extension as a Managed Installer](https://learn.microsoft.com/intune/intune-service/protect/endpoint-security-app-control-policy)
