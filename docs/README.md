# Managed Installer Toolkit documentation

![Managed Installer Toolkit documentation — Configure. Deploy. Verify.](images/managed-installer-docs-banner.svg)

The toolkit manages the **AppLocker Managed Installer rule collection** used by App Control for Business. It does not create or deploy the App Control policy itself. A separate App Control policy with **Managed Installer option 13** is required to use eligible origin claims.

**[Back to the project](../README.md)** · **[Current stable release](https://github.com/roryvossepoel/ManagedInstaller-ADMX/releases/tag/v1.1.1)** · **[Security guidance](../SECURITY.md)**

## Start

| Topic | What you'll learn |
| --- | --- |
| [Intune deployment](deployment-intune.md) | Check prerequisites, import the ADMX, configure rule slots and deploy the two scripts. |
| [Embedded configuration](embedded-configuration.md) | Deploy without an imported ADMX, using synchronized JSON in both scripts. |
| [Create a publisher rule](custom-rules.md) | Understand the five required fields and safely choose a minimum version. |
| [Retrieve publisher information](retrieving-publisher-information.md) | Verify the real installer and collect AppLocker and Authenticode metadata. |

## Understand how it works

![Managed Installer Toolkit architecture from administrator configuration through AppLocker reconciliation to separate App Control evaluation](images/managed-installer-architecture.svg)

The configuration source describes **which installer processes to track**. Detection and remediation compare that intent with the effective AppLocker policy. Windows can record origin claims for eligible new files; a separately deployed App Control policy decides whether they are authorized.

**[Full architecture and trust boundaries](architecture.md)** · **[Detection and remediation](detection-and-remediation.md)**

## Operate safely

| Topic | When it's useful |
| --- | --- |
| [Rule lifecycle](custom-rules.md#slot-identity-and-state) | Enable, change, disable or retire a stable rule slot. |
| [Diagnostics and remediation](detection-and-remediation.md) | Understand detection results and expected cleanup behavior. |
| [Troubleshooting](troubleshooting.md) | Check policy conflicts, missing origin claims, service failures and App Control blocks. |
| [Frequently asked questions](faq.md) | Review Intune import changes, native IME coexistence, signing and self-updates. |
| [Historical example library](../library/managed-installers.md) | Start from documented field examples; **verify every value against the actual signed binary**. |
| [Security policy](../SECURITY.md) | Review trust expansion, ownership, privilege and rollout risks. |

## Rule state at a glance

![Rule lifecycle: Enabled applies a stable publisher rule, Disabled or Not configured removes it after successful remediation](images/managed-installer-rule-lifecycle.svg)

**Changing an ADMX profile alone does not guarantee that local AppLocker rules are removed.** Retain the remediation until cleanup and compliance have been verified.

## Resources

[Microsoft Managed Installer documentation](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer) · [Microsoft technical reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/operations/configure-appcontrol-managed-installer) · [Acknowledgements and additional reading](resources-and-acknowledgements.md)

All repository diagrams are self-contained, editable SVGs in [`docs/images`](images/). See the [visual identity and diagram conventions](visual-style.md) for the asset index and styling guidelines. No externally hosted artwork is required.
