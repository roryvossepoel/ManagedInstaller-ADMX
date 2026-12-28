#requires -Version 5.1

<#
.SYNOPSIS
    Validates local self-contained SVG illustrations used in GitHub docs.
#>
[CmdletBinding()]
param(
    [string]$ImageDirectory = (Join-Path $PSScriptRoot '..\docs\images')
)

$ErrorActionPreference = 'Stop'
$files = @(Get-ChildItem -LiteralPath $ImageDirectory -Filter '*.svg' -File)
if ($files.Count -lt 5) {
    throw "Expected at least five branded SVG assets; found $($files.Count)."
}

foreach ($file in $files) {
    [xml]$xml = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
    $svg = $xml.DocumentElement

    if ($svg.LocalName -ne 'svg' -or $svg.NamespaceURI -ne 'http://www.w3.org/2000/svg') {
        throw "$($file.Name): the document root is not an SVG element."
    }
    if ([string]::IsNullOrWhiteSpace([string]$svg.GetAttribute('viewBox'))) {
        throw "$($file.Name): missing viewBox."
    }

    $title = $svg.SelectSingleNode("./*[local-name()='title']")
    $description = $svg.SelectSingleNode("./*[local-name()='desc']")
    if ($null -eq $title -or [string]::IsNullOrWhiteSpace($title.InnerText)) {
        throw "$($file.Name): missing accessible SVG title."
    }
    if ($null -eq $description -or [string]::IsNullOrWhiteSpace($description.InnerText)) {
        throw "$($file.Name): missing accessible SVG description."
    }

    foreach ($blockedTag in @('script', 'foreignObject', 'image')) {
        $matches = $svg.SelectNodes(".//*[local-name()='$blockedTag']")
        if ($matches.Count -gt 0) {
            throw "$($file.Name): unsupported embedded '$blockedTag' element."
        }
    }

    foreach ($node in $svg.SelectNodes(".//*[@href or @*[local-name()='href']]")) {
        foreach ($attribute in $node.Attributes) {
            if ($attribute.LocalName -eq 'href' -and $attribute.Value -notmatch '^#') {
                throw "$($file.Name): external href '$($attribute.Value)' is not allowed."
            }
        }
    }

    if ($svg.InnerXml -match '(?i)<\s*(?:script|foreignObject)\b') {
        throw "$($file.Name): contains executable or foreign embedded markup."
    }

    Write-Output "OK: $($file.Name)"
}

Write-Output "Validated: $($files.Count) standalone SVG brand assets with accessible labels."
