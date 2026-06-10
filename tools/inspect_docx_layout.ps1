param(
    [string]$DocxPath = "E:\internship dairy\review 2\review3\Abhishek_D_Internship_Report_Final (1).docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_layout_inspect"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$workspace = [System.IO.Path]::GetFullPath("E:\Smart College-ERP")
$resolvedWorkDir = [System.IO.Path]::GetFullPath($WorkDir)
if (-not $resolvedWorkDir.StartsWith($workspace, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "WorkDir must stay inside workspace: $resolvedWorkDir"
}

if (Test-Path -LiteralPath $resolvedWorkDir) {
    Remove-Item -LiteralPath $resolvedWorkDir -Recurse -Force
}
New-Item -ItemType Directory -Path $resolvedWorkDir | Out-Null

$copyPath = Join-Path $resolvedWorkDir "source.docx"
$sourceStream = [System.IO.File]::Open($DocxPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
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

$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
$wpNs = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
$aNs = "http://schemas.openxmlformats.org/drawingml/2006/main"
$docPath = Join-Path $resolvedWorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)
$ns.AddNamespace("wp", $wpNs)
$ns.AddNamespace("a", $aNs)

function Get-ParaText($p, $nsMgr) {
    return (($p.SelectNodes(".//w:t", $nsMgr) | ForEach-Object { $_.InnerText }) -join "")
}

$paras = @($doc.SelectNodes("//w:body/w:p", $ns))
$blankParas = @($paras | Where-Object {
    [string]::IsNullOrWhiteSpace((Get-ParaText $_ $ns)) -and
    $_.SelectNodes(".//w:drawing|.//w:pict|.//w:br|.//w:fldChar|.//w:instrText", $ns).Count -eq 0
})

$sections = @($doc.SelectNodes("//w:sectPr", $ns))
$tables = @($doc.SelectNodes("//w:tbl", $ns))
$drawings = @($doc.SelectNodes("//wp:inline|//wp:anchor", $ns))

Write-Output "File: $DocxPath"
Write-Output "Paragraphs: $($paras.Count)"
Write-Output "Blank body spacer paragraphs: $($blankParas.Count)"
Write-Output "Sections: $($sections.Count)"
Write-Output "Tables: $($tables.Count)"
Write-Output "Drawings: $($drawings.Count)"
Write-Output ""

for ($i = 0; $i -lt $sections.Count; $i++) {
    $sect = $sections[$i]
    $pgSz = $sect.SelectSingleNode("w:pgSz", $ns)
    $pgMar = $sect.SelectSingleNode("w:pgMar", $ns)
    $cols = $sect.SelectSingleNode("w:cols", $ns)
    $footers = @($sect.SelectNodes("w:footerReference", $ns))
    $headers = @($sect.SelectNodes("w:headerReference", $ns))
    Write-Output "Section $($i + 1): pgSz=$($pgSz.OuterXml) pgMar=$($pgMar.OuterXml) cols=$($cols.OuterXml)"
    Write-Output "  headers=$($headers.Count) footers=$($footers.Count)"
}

Write-Output ""
Write-Output "Footer files:"
Get-ChildItem -LiteralPath (Join-Path $resolvedWorkDir "word") -Filter "footer*.xml" | ForEach-Object {
    [xml]$f = Get-Content -LiteralPath $_.FullName -Raw
    $fns = New-Object System.Xml.XmlNamespaceManager($f.NameTable)
    $fns.AddNamespace("w", $wNs)
    $text = (($f.SelectNodes("//w:t|//w:instrText", $fns) | ForEach-Object { $_.InnerText }) -join " ")
    Write-Output "  $($_.Name): $text"
}
