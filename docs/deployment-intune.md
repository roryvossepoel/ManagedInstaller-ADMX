# Deploy with Microsoft Intune

This page describes the default Policy mode. To deploy without importing an ADMX, follow [Embedded configuration](embedded-configuration.md) and continue at step 3.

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

Both uploaded scripts must use the same `$configurationMode`. In Embedded mode, also verify that the configuration version and fingerprint reported by both scripts match.

## 4. App Control prerequisite

The App Control base policy must include rule option 13, **Enabled: Managed Installer**. The AppLocker policy only enables tracking and identifies trusted installer processes; it doesn't make App Control consume the resulting origin information by itself.

## 5. Pilot validation

Validate at least:

1. a device without an existing AppLocker policy;
2. a device with existing Managed Installer rules from an older script, confirming they are removed;
3. a device with unrelated rules in other AppLocker collections, confirming they are preserved;
4. rule-slot addition, modification, disablement, and reuse;
5. minimum-version enforcement;
6. per-slot `Not Configured`, `Enabled`, and `Disabled` behavior;
7. application installation and subsequent update behavior;
8. AppLocker and Code Integrity event logs.

## Updating rule details

Change the assigned slot values and let remediation reconcile the same stable slot ID. The scripts and ADMX do not need an update when a vendor changes publisher metadata or a recommended minimum version. The ADMX does not perform executable signature validation; the scripts validate the configured values, and production binaries must be verified before trust is granted.

## Replacing an existing imported template

Intune cannot import a second copy of this template with the same namespace while the original is registered. An ADML-only text improvement does not require existing tenants to reimport anything to continue operating, and the polished source retains the same namespace, slot names, and registry mappings.

To adopt an updated ADMX/ADML pair in a tenant that already uses it:

1. Inventory and export the configured 20-slot values and the profile assignments. Confirm which devices rely on them.
2. Use a test tenant or pilot to verify the updated template before altering production.
3. During a coordinated change, delete profiles that reference the existing imported template and then delete that template. Be aware this can withdraw registry configuration; keep the remediation in place and plan for its reconciliation behavior.
4. Import the new ADMX/ADML pair and recreate the device profile and assignments using the backed-up values.
5. Verify the policy registry values and the effective AppLocker Managed Installer rules, then confirm normal detection results.

Do **not** remove both the template profile and the remediation simultaneously: rules already written to the local AppLocker policy may otherwise remain. Using a different versioned namespace is possible for a future breaking schema, but side-by-side profiles writing the same registry locations can conflict.

Microsoft reference: [Replace existing ADMX files](https://learn.microsoft.com/intune/intune-service/configuration/administrative-templates-import-custom#replace-existing-admx-files).
