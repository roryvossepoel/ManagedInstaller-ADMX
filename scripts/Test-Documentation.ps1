#requires -Version 5.1

<#
.SYNOPSIS
    Checks repository Markdown for broken local links and unclosed code fences.
.DESCRIPTION
    Offline check: external URL reachability is intentionally not tested.
    Mermaid blocks are checked for a supported diagram declaration, not rendered.
#>
[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Join-Path $PSScriptRoot '..')
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RepositoryRoot).Path
$markdownFiles = @(Get-ChildItem -LiteralPath $root -Filter '*.md' -File -Recurse)
$problems = [Collections.Generic.List[string]]::new()
$localLinks = 0
$mermaidBlocks = 0

foreach ($file in $markdownFiles) {
    $relativeFile = $file.FullName.Substring($root.Length).TrimStart([char[]]@('\', '/'))
    $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8

    $fences = @([regex]::Matches($content, '(?m)^[ \t]*```'))
    if ($fences.Count % 2 -ne 0) {
        $problems.Add("$($relativeFile): unbalanced Markdown code fences.")
    }

    $diagrams = @([regex]::Matches($content, '(?ms)^[ \t]*```mermaid[ \t]*\r?\n(?<body>.*?)^[ \t]*```[ \t]*$'))
    $mermaidBlocks += $diagrams.Count
    foreach ($diagram in $diagrams) {
        $body = $diagram.Groups['body'].Value.TrimStart()
        if ($body -notmatch '^(flowchart|graph|sequenceDiagram|stateDiagram-v2|classDiagram|erDiagram|gantt|pie|gitGraph)\b') {
            $problems.Add("$($relativeFile): Mermaid block is missing a recognizable diagram type.")
        }
    }

    foreach ($match in [regex]::Matches($content, '!?\[[^\]\r\n]+\]\((?<target>[^)\s]+)')) {
        $destination = $match.Groups['target'].Value.Trim([char[]]@('<', '>'))
        if ($destination -match '^(?:[a-z][a-z0-9+.-]*:|//|#)' ) { continue }

        $path = ($destination -split '[?#]', 2)[0]
        if ([string]::IsNullOrWhiteSpace($path)) { continue }
        $decodedPath = [uri]::UnescapeDataString($path).Replace('/', [IO.Path]::DirectorySeparatorChar)
        $resolvedPath = Join-Path $file.DirectoryName $decodedPath
        $localLinks++

        if (-not (Test-Path -LiteralPath $resolvedPath)) {
            $problems.Add("$($relativeFile): broken local link '$destination'.")
        }
    }
}

if ($problems.Count -gt 0) {
    foreach ($problem in $problems) { Write-Error $problem }
    throw "$($problems.Count) documentation check(s) failed."
}

Write-Output "Validated: $($markdownFiles.Count) Markdown files, $localLinks local links, and $mermaidBlocks Mermaid diagram(s)."
