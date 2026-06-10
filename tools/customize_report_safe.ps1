param(
    [string]$OriginalDoc = "C:\Users\ADMIN\Downloads\Abhishek_D_Internship_Report_Skyllx (1).docx",
    [string]$OutDoc = "E:\Smart College-ERP\Customized_Internship_Report_SAFE.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_safe_work",
    [string]$ShotDir = "E:\Smart College-ERP\report_screenshots"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path -LiteralPath $WorkDir) {
    Remove-Item -LiteralPath $WorkDir -Recurse -Force
}
New-Item -ItemType Directory -Path $WorkDir | Out-Null
[System.IO.Compression.ZipFile]::ExtractToDirectory($OriginalDoc, $WorkDir)

$mediaMap = @{
    "fig1_login.png"           = "image3.png"
    "fig2_admin_dashboard.png" = "image4.png"
    "fig3_attendance.png"      = "image5.png"
    "fig4_marks.png"          = "image6.png"
    "fig5_fees.png"           = "image7.png"
    "fig6_notices.png"        = "image8.png"
}

foreach ($entry in $mediaMap.GetEnumerator()) {
    Copy-Item -LiteralPath (Join-Path $ShotDir $entry.Key) -Destination (Join-Path "$WorkDir\word\media" $entry.Value) -Force
}

$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
$docPath = Join-Path $WorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)

function Get-ParaText($p, $nsMgr) {
    return (($p.SelectNodes(".//w:t", $nsMgr) | ForEach-Object { $_.InnerText }) -join "")
}

function Ensure-Child($docNode, $parent, $name, $nsMgr, $wNs) {
    $child = $parent.SelectSingleNode("w:$name", $nsMgr)
    if ($null -eq $child) {
        $child = $docNode.CreateElement("w", $name, $wNs)
        $parent.AppendChild($child) | Out-Null
    }
    return $child
}

function Set-WAttr($docNode, $node, $localName, $value, $wNs) {
    $attr = $docNode.CreateAttribute("w", $localName, $wNs)
    $attr.Value = $value
    $node.Attributes.SetNamedItem($attr) | Out-Null
}

function Add-Top-Border($docNode, $p, $nsMgr, $wNs) {
    $pPr = Ensure-Child $docNode $p "pPr" $nsMgr $wNs
    $pBdr = $pPr.SelectSingleNode("w:pBdr", $nsMgr)
    if ($null -eq $pBdr) {
        $pBdr = $docNode.CreateElement("w", "pBdr", $wNs)
        $pPr.AppendChild($pBdr) | Out-Null
    }
    $top = $pBdr.SelectSingleNode("w:top", $nsMgr)
    if ($null -eq $top) {
        $top = $docNode.CreateElement("w", "top", $wNs)
        $pBdr.AppendChild($top) | Out-Null
    }
    Set-WAttr $docNode $top "val" "single" $wNs
    Set-WAttr $docNode $top "sz" "8" $wNs
    Set-WAttr $docNode $top "space" "1" $wNs
    Set-WAttr $docNode $top "color" "000000" $wNs
}

# Make the cover page less likely to overflow by trimming empty spacer paragraphs
# and reducing paragraph spacing before the existing page break.
$paras = @($doc.SelectNodes("//w:p", $ns))
for ($i = 0; $i -lt [Math]::Min(40, $paras.Count); $i++) {
    $pPr = Ensure-Child $doc $paras[$i] "pPr" $ns $wNs
    $spacing = $pPr.SelectSingleNode("w:spacing", $ns)
    if ($null -eq $spacing) {
        $spacing = $doc.CreateElement("w", "spacing", $wNs)
        $pPr.AppendChild($spacing) | Out-Null
    }
    Set-WAttr $doc $spacing "before" "0" $wNs
    Set-WAttr $doc $spacing "after" "0" $wNs
}

$paras = @($doc.SelectNodes("//w:p", $ns))
for ($i = [Math]::Min(39, $paras.Count - 1); $i -ge 0; $i--) {
    $p = $paras[$i]
    $text = Get-ParaText $p $ns
    $hasBreak = $p.SelectNodes(".//w:br[@w:type='page']", $ns).Count -gt 0
    $hasImage = $p.SelectNodes(".//w:drawing", $ns).Count -gt 0
    if ([string]::IsNullOrWhiteSpace($text) -and -not $hasBreak -and -not $hasImage) {
        $p.ParentNode.RemoveChild($p) | Out-Null
    }
}

# Add/restore the requested border line above every chapter-page department line.
$deptLine = "DEPARTMENT OF COMPUTER SCIENCE & ENGINEERING, MITE, MOODABIDRI"
$paras = @($doc.SelectNodes("//w:p", $ns))
foreach ($p in $paras) {
    if ((Get-ParaText $p $ns) -eq $deptLine) {
        Add-Top-Border $doc $p $ns $wNs
    }
}

$doc.Save($docPath)

if (Test-Path -LiteralPath $OutDoc) {
    Remove-Item -LiteralPath $OutDoc -Force
}
[System.IO.Compression.ZipFile]::CreateFromDirectory($WorkDir, $OutDoc)
Get-Item -LiteralPath $OutDoc
