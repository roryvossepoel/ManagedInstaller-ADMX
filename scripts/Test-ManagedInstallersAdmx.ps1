#requires -Version 5.1

<#
.SYNOPSIS
    Validates the Managed Installers ADMX/ADML policy contract.
.DESCRIPTION
    Verifies XML structure, localization references, all 20 rule slots, registry
    mappings and presentation fields. A changed policy identity, registry path
    or field type is treated as an error to prevent accidental policy migrations.
#>
[CmdletBinding()]
param(
    [string]$AdmxPath = (Join-Path $PSScriptRoot '..\admx\ManagedInstallers.admx'),
    [string]$AdmlPath = (Join-Path $PSScriptRoot '..\admx\en-US\ManagedInstallers.adml')
)

$ErrorActionPreference = 'Stop'

function Assert-Condition {
    param(
        [bool]$Condition,
        [string]$Message
    )
    if (-not $Condition) { throw "ADMX/ADML validation failed: $Message" }
}

Assert-Condition (Test-Path -LiteralPath $AdmxPath -PathType Leaf) "Missing ADMX: $AdmxPath"
Assert-Condition (Test-Path -LiteralPath $AdmlPath -PathType Leaf) "Missing ADML: $AdmlPath"

$admxContent = Get-Content -LiteralPath $AdmxPath -Raw -Encoding UTF8
$admlContent = Get-Content -LiteralPath $AdmlPath -Raw -Encoding UTF8
[xml]$admx = $admxContent
[xml]$adml = $admlContent

$definitions = $admx.policyDefinitions
$resources = $adml.policyDefinitionResources
Assert-Condition ([string]$definitions.schemaVersion -eq '1.0') 'Unexpected ADMX schema version.'
Assert-Condition ([string]$resources.schemaVersion -eq '1.0') 'Unexpected ADML schema version.'
Assert-Condition ([string]$definitions.policyNamespaces.target.namespace -eq 'Policies.ManagedInstallers') 'Policy namespace changed.'
Assert-Condition ([string]$definitions.policyNamespaces.target.prefix -eq 'managedInstallers') 'Policy prefix changed.'
Assert-Condition ([string]$definitions.resources.minRequiredRevision -eq '1.0') 'Required resource revision changed.'
Assert-Condition ([string]$definitions.categories.category.name -eq 'ManagedInstallers') 'Policy category changed.'
Assert-Condition ([string]$definitions.supportedOn.definitions.definition.name -eq 'SUPPORTED_Windows10') 'Supported OS definition changed.'

$stringValues = @{}
foreach ($item in @($resources.resources.stringTable.string)) {
    $id = [string]$item.id
    Assert-Condition (-not $stringValues.ContainsKey($id)) "Duplicate string ID '$id'."
    Assert-Condition (-not [string]::IsNullOrWhiteSpace($item.InnerText)) "Empty localized string '$id'."
    $stringValues[$id] = $item.InnerText
}

$presentations = @{}
foreach ($item in @($resources.resources.presentationTable.presentation)) {
    $id = [string]$item.id
    Assert-Condition (-not $presentations.ContainsKey($id)) "Duplicate presentation ID '$id'."
    $presentations[$id] = $item
}

foreach ($reference in [regex]::Matches($admxContent, '\$\((string|presentation)\.([^)]+)\)')) {
    $kind = $reference.Groups[1].Value
    $id = $reference.Groups[2].Value
    if ($kind -eq 'string') {
        Assert-Condition ($stringValues.ContainsKey($id)) "Missing localized string '$id'."
    }
    else {
        Assert-Condition ($presentations.ContainsKey($id)) "Missing presentation '$id'."
    }
}

$expectedFields = [ordered]@{
    Name = 128
    Publisher = 512
    Product = 255
    Binary = 255
    MinimumVersion = 32
}
$policies = @($definitions.policies.policy)
Assert-Condition ($policies.Count -eq 20) "Expected exactly 20 policies, found $($policies.Count)."

$seenNames = @{}
foreach ($index in 1..20) {
    $slot = '{0:D2}' -f $index
    $policyName = "Rule$slot"
    $policyList = @($policies | Where-Object { $_.name -eq $policyName })
    Assert-Condition ($policyList.Count -eq 1) "Expected exactly one policy named '$policyName'."
    $policy = $policyList[0]

    Assert-Condition (-not $seenNames.ContainsKey($policyName)) "Duplicate policy '$policyName'."
    $seenNames[$policyName] = $true

    $expectedKey = "Software\Policies\ManagedInstallers\Rules\$slot"
    Assert-Condition ([string]$policy.class -eq 'Machine') "$policyName must be machine-scoped."
    Assert-Condition ([string]$policy.key -ceq $expectedKey) "$policyName registry key changed."
    Assert-Condition ([string]$policy.valueName -ceq 'Enabled') "$policyName enabled value name changed."
    Assert-Condition ([string]$policy.parentCategory.ref -eq 'ManagedInstallers') "$policyName category changed."
    Assert-Condition ([string]$policy.supportedOn.ref -eq 'SUPPORTED_Windows10') "$policyName supportedOn reference changed."
    Assert-Condition ([string]$policy.displayName -eq '$(string.' + $policyName + ')') "$policyName display string reference changed."
    Assert-Condition ([string]$policy.explainText -eq '$(string.Rule_Help)') "$policyName help reference changed."
    Assert-Condition ([string]$policy.presentation -eq '$(presentation.RuleOptions)') "$policyName presentation changed."
    Assert-Condition ([string]$policy.enabledValue.decimal.value -eq '1') "$policyName Enabled must write DWORD 1."
    Assert-Condition ([string]$policy.disabledValue.decimal.value -eq '0') "$policyName Disabled must write DWORD 0."
    Assert-Condition ($null -eq $policy.enabledList -and $null -eq $policy.disabledList) "$policyName has unexpected registry writes."

    $elements = @($policy.elements.ChildNodes | Where-Object { $_.NodeType -eq [System.Xml.XmlNodeType]::Element })
    Assert-Condition ($elements.Count -eq $expectedFields.Count) "$policyName must have exactly five text fields."
    $fieldIndex = 0
    foreach ($entry in $expectedFields.GetEnumerator()) {
        $element = $elements[$fieldIndex]
        Assert-Condition ($element.LocalName -eq 'text') "$policyName field $fieldIndex is not a text field."
        Assert-Condition ([string]$element.id -ceq $entry.Key) "$policyName field $fieldIndex identity changed."
        Assert-Condition ([string]$element.valueName -ceq $entry.Key) "$policyName field $($entry.Key) registry value changed."
        Assert-Condition ([string]$element.required -eq 'true') "$policyName field $($entry.Key) must be required."
        Assert-Condition ([int]$element.maxLength -eq $entry.Value) "$policyName field $($entry.Key) maxLength changed."
        Assert-Condition ([string]::IsNullOrEmpty([string]$element.key)) "$policyName field $($entry.Key) must inherit the slot key."
        $fieldIndex++
    }
}

$presentation = $presentations['RuleOptions']
Assert-Condition ($null -ne $presentation) 'Missing RuleOptions presentation.'
$boxes = @($presentation.textBox)
Assert-Condition ($boxes.Count -eq $expectedFields.Count) 'RuleOptions must have five text boxes.'
$fieldIndex = 0
foreach ($entry in $expectedFields.GetEnumerator()) {
    $box = $boxes[$fieldIndex]
    Assert-Condition ([string]$box.refId -ceq $entry.Key) "Presentation field $fieldIndex must be '$($entry.Key)'."
    Assert-Condition (-not [string]::IsNullOrWhiteSpace($box.label.InnerText)) "Missing label for '$($entry.Key)'."
    $fieldIndex++
}

Write-Output 'Validated: 20 machine policies, stable registry mappings, five required fields per slot, and all ADMX/ADML localization references.'
