param(
    [string]$SourceDoc = "E:\internship dairy\review 2\review3\Abhishek_D_Internship_Report_Final (1).docx",
    [string]$OutDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_single_line_box.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_single_line_box_work"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$workspace = [System.IO.Path]::GetFullPath("E:\Smart College-ERP")
$resolvedWorkDir = [System.IO.Path]::GetFullPath($WorkDir)
$resolvedOutDoc = [System.IO.Path]::GetFullPath($OutDoc)
if (-not $resolvedWorkDir.StartsWith($workspace, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "WorkDir must stay inside workspace: $resolvedWorkDir"
}
if (-not $resolvedOutDoc.StartsWith($workspace, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "OutDoc must stay inside workspace: $resolvedOutDoc"
}

if (Test-Path -LiteralPath $resolvedWorkDir) {
    Remove-Item -LiteralPath $resolvedWorkDir -Recurse -Force
}
New-Item -ItemType Directory -Path $resolvedWorkDir | Out-Null

$copyPath = Join-Path $resolvedWorkDir "source.docx"
$sourceStream = [System.IO.File]::Open($SourceDoc, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
try {
    $targetStream = [System.IO.File]::Open($copyPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try {
        $sourceStream.CopyTo($targetStream)
    } finally {
        $targetStream.Dispose()
    }
} finally {
    $sourceStream.Dispose()
}

[System.IO.Compression.ZipFile]::ExtractToDirectory($copyPath, $resolvedWorkDir)
Remove-Item -LiteralPath $copyPath -Force

$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
$docPath = Join-Path $resolvedWorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)

function Set-WAttr($xmlDoc, $node, $localName, $value) {
    $attr = $xmlDoc.CreateAttribute("w", $localName, $script:wNs)
    $attr.Value = $value
    $node.Attributes.SetNamedItem($attr) | Out-Null
}

function Ensure-Child-Before($xmlDoc, $parent, $name, $beforeNames) {
    $child = $parent.SelectSingleNode("w:$name", $script:ns)
    if ($null -ne $child) {
        return $child
    }
    $child = $xmlDoc.CreateElement("w", $name, $script:wNs)
    $before = $null
    foreach ($candidateName in $beforeNames) {
        $before = $parent.SelectSingleNode("w:$candidateName", $script:ns)
        if ($null -ne $before) {
            break
        }
    }
    if ($null -ne $before) {
        $parent.InsertBefore($child, $before) | Out-Null
    } else {
        $parent.AppendChild($child) | Out-Null
    }
    return $child
}

function Set-BorderLine($border, $size, $space) {
    Set-WAttr $script:doc $border "val" "single"
    Set-WAttr $script:doc $border "sz" $size
    Set-WAttr $script:doc $border "space" $space
    Set-WAttr $script:doc $border "color" "000000"
}

$sectionCount = 0
foreach ($sectPr in @($doc.SelectNodes("//w:sectPr", $ns))) {
    $pgBorders = Ensure-Child-Before $doc $sectPr "pgBorders" @("cols", "docGrid")
    Set-WAttr $doc $pgBorders "offsetFrom" "page"
    foreach ($side in @("top", "left", "bottom", "right")) {
        $border = $pgBorders.SelectSingleNode("w:$side", $ns)
        if ($null -eq $border) {
            $border = $doc.CreateElement("w", $side, $wNs)
            $pgBorders.AppendChild($border) | Out-Null
        }
        Set-BorderLine $border "4" "20"
    }
    $sectionCount++
}

$tableCount = 0
foreach ($tblBorders in @($doc.SelectNodes("//w:tblBorders", $ns))) {
    foreach ($side in @("top", "left", "bottom", "right")) {
        $border = $tblBorders.SelectSingleNode("w:$side", $ns)
        if ($null -ne $border) {
            Set-BorderLine $border "4" "0"
        }
    }
    $tableCount++
}

$paragraphBorderCount = 0
foreach ($pBdr in @($doc.SelectNodes("//w:pBdr", $ns))) {
    foreach ($side in @("top", "left", "bottom", "right")) {
        $border = $pBdr.SelectSingleNode("w:$side", $ns)
        if ($null -ne $border) {
            Set-BorderLine $border "4" "1"
            $paragraphBorderCount++
        }
    }
}

$doc.Save($docPath)

if (Test-Path -LiteralPath $resolvedOutDoc) {
    Remove-Item -LiteralPath $resolvedOutDoc -Force
}
[System.IO.Compression.ZipFile]::CreateFromDirectory($resolvedWorkDir, $resolvedOutDoc)

Write-Output "Created: $resolvedOutDoc"
Write-Output "Sections with single-line page box: $sectionCount"
Write-Output "Table border sets normalized: $tableCount"
Write-Output "Paragraph border lines normalized: $paragraphBorderCount"
