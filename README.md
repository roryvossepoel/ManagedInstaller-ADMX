# Managed Installer Toolkit

![Managed Installer Toolkit — controlled trust for Windows app delivery](docs/images/managed-installer-banner.svg)

<div align="center">

[![Validate](https://github.com/roryvossepoel/ManagedInstaller-ADMX/actions/workflows/validate.yml/badge.svg)](https://github.com/roryvossepoel/ManagedInstaller-ADMX/actions/workflows/validate.yml)
[![Latest release](https://img.shields.io/github/v/release/roryvossepoel/ManagedInstaller-ADMX?display_name=tag&color=39BCC7&labelColor=18394D)](https://github.com/roryvossepoel/ManagedInstaller-ADMX/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-B8EB7D?labelColor=18394D)](LICENSE)

**[Quick start](#quick-start) · [Documentation](docs/README.md) · [Architecture](docs/architecture.md) · [Intune deployment](docs/deployment-intune.md) · [Examples](library/managed-installers.md) · [Troubleshooting](docs/troubleshooting.md)**

</div>

**Publisher-scoped Managed Installer rules for App Control for Business.** Control selected installer and updater processes using a reusable ADMX template or embedded configuration, with Intune detection and remediation to reconcile the local AppLocker policy.

---

> [!IMPORTANT]
> **This toolkit configures Managed Installer tracking; it does not deploy or enforce an App Control for Business policy.** To authorize files through their Managed Installer origin, a separate App Control policy must enable rule option **13 — Enabled: Managed Installer**. Use an audit-first pilot before enforcing App Control.

## At a glance

| Capability | What it provides |
| --- | --- |
| **20 reusable rule slots** | One publisher/product/binary/minimum-version condition per machine-scoped ADMX policy |
| **Two configuration modes** | Imported ADMX + Intune profile (**Policy**) or local script JSON (**Embedded**) |
| **Desired-state reconciliation** | Intune detection checks the effective rules; remediation applies the configured collection |
| **Stable slot identities** | Editing slot 04 updates its rule instead of creating duplicates |
| **Explicit trust decisions** | No vendor presets, no automatic GitHub catalog updates, and no outbound dependency |
| **Lifecycle management** | Disabling or unconfiguring a slot removes its previously managed rule during the next assigned remediation |

The [v1.1.1 release](https://github.com/roryvossepoel/ManagedInstaller-ADMX/releases/tag/v1.1.1) is the current stable distribution. The repository may contain changes still under review; use a tagged release for production deployments.

## How it works

![Managed Installer Toolkit architecture — configure the rules, reconcile the AppLocker policy, then evaluate eligible origin through a separate App Control policy](docs/images/managed-installer-architecture.svg)

[Explore the complete trust model](docs/architecture.md) · [Review the security boundaries](SECURITY.md)


The ADMX writes configuration values only. The scripts validate those values and reconcile the Windows AppLocker **ManagedInstaller** rule collection. Windows tracks matching installer processes; App Control independently decides whether to trust eligible origin claims. Existing files are **not retroactively tagged**.

**Important:** Windows honors Managed Installer origin claims only on the **Windows OS volume**. Installation to another volume requires other App Control authorization rules. See [Microsoft's Managed Installer documentation](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer).

## Choose a configuration mode

| | Policy mode (default) | Embedded mode |
| --- | --- | --- |
| Configuration source | Imported ADMX settings in Intune | JSON block inside **both** PowerShell scripts |
| Best suited for | Centrally edited device configuration profiles | Environments that avoid custom ADMX imports |
| Rule identity | Fixed slots 01–20 | Fixed slot identifiers from JSON |
| Configuration drift | Detected against the ADMX-backed registry intent | Compare configuration version and SHA-256 fingerprint |
| Required runtime | Detection + remediation, as SYSTEM | Detection + remediation, as SYSTEM |

Only one mode is active at a time; **there is no fallback**. The mode in the detection script must match the remediation script.

## Quick start

1. **Review the trust boundary.** Choose a dedicated signed installer or updater whose execution, download sources, arguments and installation location are controlled. Verify its publisher details against the actual deployed binary.
2. **Configure one mode.** Import [ManagedInstallers.admx](admx/ManagedInstallers.admx) with its [en-US ADML](admx/en-US/ManagedInstallers.adml) and enable one rule slot, **or** configure identical Embedded JSON in both scripts.
3. **Deploy detection and remediation.** Use [Detect-ManagedInstallers.ps1](scripts/Detect-ManagedInstallers.ps1) and [Remediate-ManagedInstallers.ps1](scripts/Remediate-ManagedInstallers.ps1) in Intune Remediations, running as **SYSTEM** in **64-bit PowerShell**.
4. **Configure App Control separately.** Deploy an App Control for Business policy with option **13**. Prefer audit mode for the pilot.
5. **Validate end-to-end.** Check effective AppLocker rules, install a fresh test application using the chosen installer, inspect the origin claim, and review App Control audit/enforcement events.

Follow the [complete Intune deployment guide](docs/deployment-intune.md) or [Embedded mode guide](docs/embedded-configuration.md) before production use.

## A Managed Installer rule

Each enabled ADMX slot contains **five required fields**:

| Field | Fictional example | Purpose |
| --- | --- | --- |
| Name | `Example Software Agent` | Operator-friendly rule name |
| Publisher | `O=EXAMPLE ORGANIZATION, C=US` | Exact publisher identity |
| Product | `EXAMPLE SOFTWARE AGENT` | Exact signed product identity |
| Binary | `EXAMPLEAGENT.EXE` | Executable name, not a path |
| MinimumVersion | `1.0.0.0` | Four-part minimum version; upper bound is `*` |

The values above are illustrative, **not** a trusted preset. Use [the metadata collection guide](docs/retrieving-publisher-information.md) to obtain values and review [custom rule validation](docs/custom-rules.md).

## Rule lifecycle

| ADMX state | Desired state | Effect after remediation |
| --- | --- | --- |
| **Enabled** | Include this slot's rule | Create or update its publisher condition |
| **Disabled** | Exclude the slot | Remove its previously managed rule |
| **Not configured** | Exclude the slot | Remove its previously managed rule |

**Removal requires the remediation to remain assigned and run successfully.** Deleting the ADMX profile and remediation at the same time may leave previously written AppLocker rules on devices.

![Managed Installer ADMX rule lifecycle — Enabled creates or updates, while Disabled and Not configured remove the previously deployed rule after remediation](docs/images/managed-installer-rule-lifecycle.svg)

## Security and coexistence

> [!WARNING]
> **Exclusive Managed Installer collection ownership.** The toolkit treats the entire local AppLocker `ManagedInstaller` collection as its desired state, not just rules it originally created. It can remove other local Managed Installer rules during reconciliation. **Do not assume it can safely run alongside Intune's built-in policy that designates the Intune Management Extension as a Managed Installer**, or alongside another AppLocker/MDM/GPO source managing the same collection. Evaluate policy ownership and conflicts in a pilot first.

- **Narrow the trust boundary.** Publisher conditions are not a guarantee of harmless installation. The scripts validate rule fields; they do **not** cryptographically verify an installed executable's signature or the safety of everything it can write.
- **Expect operational limitations.** Files installed before tracking was enabled have no retroactive MI origin. Self-updates, process-tree breaks, and installations to non-OS volumes may require explicit App Control allow rules.
- **Preserve other AppLocker rules.** Remediation is designed to preserve unrelated EXE, DLL, MSI, Script, and packaged-app rules. Test coexistence with existing security baselines.
- **Keep enforcement separate.** Managed Installer origins alone do not enable App Control enforcement, override explicit deny rules, or authorize kernel drivers.

See [Security policy](SECURITY.md), [architecture and policy ownership](docs/architecture.md), and the [Microsoft platform reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer).

## Updating an existing Intune ADMX import

Intune cannot import a second copy of this template with the same namespace and settings. Existing deployments **do not need to reimport** cosmetic ADMX/ADML changes to continue working. When a replacement is necessary, deleting dependent profiles and the existing import is part of the Microsoft-documented process; plan the transition and retain remediation until the final state is verified. See [migration guidance](docs/deployment-intune.md#replacing-an-existing-imported-template).

## Documentation

| Start here | Operate and troubleshoot |
| --- | --- |
| [Documentation index](docs/README.md) | [Detection and remediation](docs/detection-and-remediation.md) |
| [Architecture & trust boundaries](docs/architecture.md) | [Troubleshooting](docs/troubleshooting.md) |
| [Embedded configuration](docs/embedded-configuration.md) | [Frequently asked questions](docs/faq.md) |
| [Creating and validating rules](docs/custom-rules.md) | [Managed Installer example library](library/managed-installers.md) |
| [Retrieving publisher metadata](docs/retrieving-publisher-information.md) | [Related resources & acknowledgements](docs/resources-and-acknowledgements.md) |

## Versioning and contribution

The project follows [Semantic Versioning](https://semver.org/). Policy slots retain their registry identities across nonbreaking releases. Review [the changelog](CHANGELOG.md), [contribution guide](CONTRIBUTING.md), and [license](LICENSE). Contributions and narrowly scoped issue reports are welcome.
