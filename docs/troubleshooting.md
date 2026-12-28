# Troubleshooting

Start by identifying which layer is failing. A valid ADMX profile, a compliant AppLocker Managed Installer collection, an origin claim on a file, and an App Control execution decision are **four separate checks**.

| Symptom | First check | Next action |
| --- | --- | --- |
| No rule slots detected | `HKLM:\Software\Policies\ManagedInstallers\Rules` | Verify profile assignment, Policy/Embedded mode, and whether `Enabled=1` is actually written. |
| Remediation repeatedly reports extra MI rules | `Get-AppLockerPolicy -Local -Xml` vs `-Effective -Xml` | Identify other sources, especially the built-in Intune Management Extension Managed Installer policy, GPO, or MDM. |
| Rule is effective but files are not tagged | New installation performed after MI tracking started | Verify the actual installer process/child processes, trusted install location, and the OS volume. |
| File has an origin claim but execution is blocked | App Control option 13 and Code Integrity events | Check explicit deny rules, origin-claim eligibility, policy audit/enforced mode, and other applicable policy conditions. |
| A self-updating app stops working | Process that wrote the updated binary | Reinstall/update through the designated Managed Installer, or use explicit App Control authorization where justified. |


## Configuration isn't detected

Verify the ADMX-backed registry values:

```powershell
Get-ChildItem 'HKLM:\Software\Policies\ManagedInstallers' -Recurse |
    ForEach-Object {
        $_.PSPath
        Get-ItemProperty $_.PSPath
    }
```

Rule configuration is stored below `HKLM:\Software\Policies\ManagedInstallers\Rules\01` through `20`. If none of these slots contains an `Enabled` value, detection expects the Managed Installer collection to be empty and remediation removes any existing local Managed Installer rules.

## No enabled rules

This is valid when all slots are Disabled **or** Not configured. In Policy mode, an empty desired rule set requests cleanup of local Managed Installer rules and toolkit infrastructure rules. Keep the remediation assigned until detection reports compliance after the final rule is removed.

In Embedded mode, an empty JSON array is rejected unless deliberate cleanup has been enabled in **both** scripts. See [Embedded configuration](embedded-configuration.md#empty-configuration-protection).

## Unexpected Managed Installer rules remain

The enabled ADMX slots are the complete desired state. Inspect both policy views:

```powershell
Get-AppLockerPolicy -Local -Xml
Get-AppLockerPolicy -Effective -Xml
```

Rules present in Local are removed during remediation. If an additional rule exists only in Effective, another policy source such as domain Group Policy or MDM is contributing it. Remove the conflicting Managed Installer configuration at its source; repeatedly changing the local registry won't override that policy source.

## Invalid Managed Installer rule

Check the Intune Remediation output and `%ProgramData%\ManagedInstallers\Remediation.log`. Common causes include:

- incomplete four-part version;
- publisher missing `O=`;
- wildcard in publisher or product;
- executable specified as a full path;
- blocked generic executable.

## Required service isn't running

Inspect:

```powershell
Get-Service AppIDSvc, appid, applockerfltr
```

The remediation invokes:

```powershell
appidtel.exe start -mionly
```

Investigate AppLocker/Application Identity event logs when services don't start.

## Policy binary missing

The detection script checks:

```text
%windir%\System32\AppLocker\ManagedInstaller.AppLocker
```

On a 32-bit process running on 64-bit Windows it uses `Sysnative`. Confirm the remediation ran as SYSTEM in 64-bit PowerShell and that `Set-AppLockerPolicy` completed successfully.

For enabled rules, remediation starts Managed Installer tracking with `appidtel.exe start -mionly`, merges the desired AppLocker rules, then waits up to five minutes for the services and compiled policy. This order matches the current remediation script. For manual inspection, run:

```powershell
Get-ChildItem "$env:windir\System32\AppLocker" -Force
Get-AppLockerPolicy -Effective -Xml
```

The effective policy must contain EXE, DLL, and ManagedInstaller rule collections. If the rule is effective but `ManagedInstaller.AppLocker` is still absent after remediation, inspect the AppLocker/Application Identity event logs and the remediation transcript.

## Unexpected application blocks

Immediately review all existing AppLocker collections. Empty collections configured as `NotConfigured` can become enforced after policy merges when a rule is added. The toolkit doesn't intentionally create empty Appx, MSI, or Script collections.

Don't remove AppLocker or App Control policies blindly. Follow your recovery process and test cleanup on a representative device.

## Origin claim missing or ignored

Use an **actually new** file written by the designated installer after tracking started. A file installed beforehand is not retroactively tagged.

```powershell
fsutil.exe file queryEA "C:\Program Files\Example Application\Application.exe"
```

Look for `$KERNEL.SMARTLOCKER.ORIGINCLAIM`. Microsoft documents that Managed Installer origin claims are only trusted on the **Windows OS volume**. An origin claim can exist without resulting in execution authorization; review the process tree, active App Control policy (option 13), Code Integrity logs and any explicit deny rules. See the [Managed Installer technical reference](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/operations/configure-appcontrol-managed-installer).

## Self-updating application still blocked

Managed Installer tagging is heuristic. Confirm the process writing the updated files is the binary defined as Managed Installer and that it was restarted after the policy became active. Some application and driver update paths still require explicit App Control rules.
