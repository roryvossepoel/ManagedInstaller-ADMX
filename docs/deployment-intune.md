# Deploy with Microsoft Intune

This page describes the default Policy mode. To deploy without importing an ADMX, follow [Embedded configuration](embedded-configuration.md) and continue at step 3.

## Preflight: confirm policy ownership

Before creating a template or remediation assignment, confirm all of the following:

| Check | Why it matters |
| --- | --- |
| **Existing Managed Installer policies** | Intune can separately designate the Intune Management Extension (IME) as a Managed Installer. This toolkit reconciles the complete local MI collection and should not be assumed compatible with the native IME policy or another GPO/MDM owner. |
| **App Control policy** | Managed Installer origin is only considered if a separately deployed App Control policy enables option **13**. Prefer an audit-first test. |
| **Trusted process** | Collect the publisher, product, binary, and version from the actual signed executable. Review its privilege level, update channel, command-line inputs, and user-writable paths. |
| **Install location** | Windows honors Managed Installer origin claims on the **Windows OS volume** only. Files on other volumes require another applicable App Control allow rule. |
| **Pilot and rollback** | Save the existing AppLocker and App Control configuration. Test installation, rule removal, and recovery on representative devices before broad assignment. |

See the [architecture and ownership guide](architecture.md), [security policy](../SECURITY.md), and [Microsoft's Managed Installer reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/configure-authorized-apps-deployed-with-a-managed-installer).

## 1. Import the Administrative Template

In the Intune admin center:

1. Go to **Devices > Manage devices > Configuration > Import ADMX**.
2. Upload `admx/ManagedInstallers.admx` together with `admx/en-US/ManagedInstallers.adml` as the language resource.
3. Select `en-US`, review the import and confirm.
4. Wait until the import reports **Available**.

## 2. Create the configuration profile

1. Create a Windows profile using **Imported Administrative templates**.
2. Open **Managed Installers**.
3. Enable at least one **Managed Installer 01–20** setting.
4. Enter all five fields, using a verified local binary or the [example library](../library/managed-installers.md) as a starting point.
5. Assign the profile to a device-based pilot group.

There is no global enable switch. To remove a rule, set its slot to **Not configured**; detection requests remediation and remediation rebuilds the Managed Installer collection without that rule. This also works for the final configured slot. Setting a slot to **Disabled** has the same removal effect while retaining an explicit off-state in the profile.

## 3. Create the Remediation

Create an Intune Remediation with:

| Setting | Value |
|---|---|
| Detection script | `scripts/Detect-ManagedInstallers.ps1` |
| Remediation script | `scripts/Remediate-ManagedInstallers.ps1` |
| Run using logged-on credentials | No |
| Enforce script signature check | According to your signing process |
| Run in 64-bit PowerShell | Yes |

Use a conservative schedule during the pilot. A daily schedule is normally sufficient after deployment stabilizes.

> [!CAUTION]
> Do not deploy the toolkit's remediation to devices where an existing Managed Installer policy source has not been reviewed. The remediation may remove other **local** Managed Installer rules, and a conflicting effective policy source can repeatedly reintroduce rules.

Both uploaded scripts must use the same `$configurationMode`. In Embedded mode, also verify that the configuration version and fingerprint reported by both scripts match.

## 4. App Control prerequisite

The deployed App Control for Business policy configuration must enable rule option **13 — Enabled: Managed Installer**. This option is separate from the AppLocker configuration that identifies the installer processes and enables tracking. Deploy an App Control policy in **audit mode** before enforcing it, and verify any needed explicit allow rules for already-installed software, drivers, and other software that does not receive eligible origin claims.

## 5. Pilot validation

Validate at least:

1. a device without an existing AppLocker policy;
2. a device with existing Managed Installer rules from an older script, confirming they are removed;
3. a device with unrelated rules in other AppLocker collections, confirming they are preserved;
4. rule-slot addition, modification, disablement, and reuse;
5. minimum-version enforcement;
6. per-slot `Not Configured`, `Enabled`, and `Disabled` behavior;
7. application installation and subsequent update behavior;
8. AppLocker and Code Integrity event logs;
9. an app installed **before** tracking was enabled (it should not gain a retroactive Managed Installer origin claim);
10. installation to the Windows OS volume versus a non-OS volume;
11. self-update and child-process behavior, including whether the installer launches the app at the end of installation;
12. coexistence with any built-in Intune IME Managed Installer or GPO/MDM AppLocker source.

For the origin-claim check, install a fresh pilot app and run:

```powershell
fsutil.exe file queryEA "C:\Program Files\Example Application\Application.exe"
```

Look for `$KERNEL.SMARTLOCKER.ORIGINCLAIM` and use the [Microsoft technical reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/operations/configure-appcontrol-managed-installer) to interpret its bytes. An origin claim alone does **not** prove that App Control will authorize execution; confirm audit or enforcement decisions separately. See [troubleshooting](troubleshooting.md) for a diagnostic matrix.

## Updating rule details

Change the assigned slot values and let remediation reconcile the same stable slot ID. The scripts and ADMX do not need an update when a vendor changes publisher metadata or a recommended minimum version. The ADMX does not perform executable signature validation; the scripts validate the configured values, and production binaries must be verified before trust is granted.

## Replacing an existing imported template

Intune cannot import a second copy of this template with the same namespace while the original is registered. An ADML-only text improvement does not require existing tenants to reimport anything to continue operating, and the polished source retains the same namespace, slot names, and registry mappings.

For a deliberate template replacement, distinguish continuity from decommissioning. In Policy mode, a temporary absence of all configured slots can be interpreted as a request to clean up the local Managed Installer and toolkit infrastructure rules.

1. Inventory and export the configured 20-slot values and profile assignments. Back up the existing AppLocker policy and confirm which devices rely on it.
2. Use a test tenant or pilot to verify the updated template before altering production.
3. For continuity, pause or exclude only this toolkit's Policy-mode remediation on the affected pilot devices before withdrawing dependent profiles. Verify that the assignment change has taken effect and that no remediation run is in progress. Do not disable the broader App Control policy.
4. During the coordinated change, delete profiles that reference the existing imported template and then delete that template. Registry configuration may be withdrawn during this gap.
5. Import the new ADMX/ADML pair and recreate the device profile and assignments using the backed-up values.
6. Verify that the expected slot values are present on the pilot endpoint and compare the local and effective AppLocker policy with the backup. Only then resume the toolkit remediation, check normal detection and verify the resulting local/effective Managed Installer rules before expanding the change.

For deliberate decommissioning, use a separate, planned cleanup and verify the effective rule state before withdrawing the remediation. Merely removing both assignments does not ensure that previously written local rules are removed. A different versioned namespace is possible for a future breaking schema, but side-by-side profiles writing the same registry locations can conflict.

Microsoft reference: [Replace existing ADMX files](https://learn.microsoft.com/intune/intune-service/configuration/administrative-templates-import-custom#replace-existing-admx-files).
