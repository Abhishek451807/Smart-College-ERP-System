param(
    [string]$WorkDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Skyllx_customized.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_work",
    [string]$ShotDir = "E:\Smart College-ERP\report_screenshots"
)

$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path -LiteralPath $WorkDir) {
    Remove-Item -LiteralPath $WorkDir -Recurse -Force
}
New-Item -ItemType Directory -Path $WorkDir | Out-Null
[System.IO.Compression.ZipFile]::ExtractToDirectory($WorkDoc, $WorkDir)

$mediaMap = @{
    "fig1_login.png"           = "image3.png"
    "fig2_admin_dashboard.png" = "image4.png"
    "fig3_attendance.png"      = "image5.png"
    "fig4_marks.png"          = "image6.png"
    "fig5_fees.png"           = "image7.png"
    "fig6_notices.png"        = "image8.png"
}

foreach ($entry in $mediaMap.GetEnumerator()) {
    $source = Join-Path $ShotDir $entry.Key
    $target = Join-Path (Join-Path $WorkDir "word\media") $entry.Value
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Missing screenshot: $source"
    }
    Copy-Item -LiteralPath $source -Destination $target -Force
}

$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
$rNs = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
$pkgRelNs = "http://schemas.openxmlformats.org/package/2006/relationships"
$ctNs = "http://schemas.openxmlformats.org/package/2006/content-types"

$docPath = Join-Path $WorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)
$ns.AddNamespace("r", $rNs)

function Get-ParaText($p, $nsMgr) {
    return (($p.SelectNodes(".//w:t", $nsMgr) | ForEach-Object { $_.InnerText }) -join "")
}

function Ensure-Child($docNode, $parent, $name, $nsUri) {
    $child = $parent.SelectSingleNode("w:$name", $script:ns)
    if ($null -eq $child) {
        $child = $docNode.CreateElement("w", $name, $nsUri)
        $parent.AppendChild($child) | Out-Null
    }
    return $child
}

function Set-WAttr($docNode, $node, $localName, $value) {
    $attr = $docNode.CreateAttribute("w", $localName, $script:wNs)
    $attr.Value = $value
    $node.Attributes.SetNamedItem($attr) | Out-Null
}

# Remove the repeated department line from the body; it belongs in the footer.
$deptLine = "DEPARTMENT OF COMPUTER SCIENCE & ENGINEERING, MITE, MOODABIDRI"
$paras = @($doc.SelectNodes("//w:p", $ns))
foreach ($p in $paras) {
    if ((Get-ParaText $p $ns) -eq $deptLine) {
        $p.ParentNode.RemoveChild($p) | Out-Null
    }
}

# Tighten the cover page so the bottom matter stays on page one.
$paras = @($doc.SelectNodes("//w:p", $ns))
for ($i = 0; $i -lt [Math]::Min(40, $paras.Count); $i++) {
    $p = $paras[$i]
    $pPr = Ensure-Child $doc $p "pPr" $wNs
    $spacing = $pPr.SelectSingleNode("w:spacing", $ns)
    if ($null -eq $spacing) {
        $spacing = $doc.CreateElement("w", "spacing", $wNs)
        $pPr.AppendChild($spacing) | Out-Null
    }
    Set-WAttr $doc $spacing "before" "0"
    Set-WAttr $doc $spacing "after" "0"
    Set-WAttr $doc $spacing "line" "240"
    Set-WAttr $doc $spacing "lineRule" "auto"
}

# Remove empty spacer paragraphs on the cover page, keeping the explicit page break.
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

# Add a proper footer with a top border line and the department text.
$footerXml = @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="$wNs" xmlns:r="$rNs">
  <w:p>
    <w:pPr>
      <w:pStyle w:val="Footer"/>
      <w:jc w:val="center"/>
      <w:pBdr>
        <w:top w:val="single" w:sz="8" w:space="1" w:color="000000"/>
      </w:pBdr>
      <w:spacing w:before="0" w:after="0"/>
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:b/>
        <w:sz w:val="16"/>
        <w:szCs w:val="16"/>
      </w:rPr>
      <w:t>$deptLine</w:t>
    </w:r>
  </w:p>
</w:ftr>
"@
Set-Content -LiteralPath (Join-Path $WorkDir "word\footer1.xml") -Value $footerXml -Encoding UTF8

$relsPath = Join-Path $WorkDir "word\_rels\document.xml.rels"
[xml]$rels = Get-Content -LiteralPath $relsPath -Raw
$existingFooter = $rels.Relationships.Relationship | Where-Object { $_.Target -eq "footer1.xml" }
if ($existingFooter) {
    $footerRid = $existingFooter.Id
} else {
    $maxId = 0
    foreach ($rel in $rels.Relationships.Relationship) {
        if ($rel.Id -match "^rId(\d+)$") {
            $maxId = [Math]::Max($maxId, [int]$Matches[1])
        }
    }
    $footerRid = "rId$($maxId + 1)"
    $relNode = $rels.CreateElement("Relationship", $pkgRelNs)
    $relNode.SetAttribute("Id", $footerRid)
    $relNode.SetAttribute("Type", "http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer")
    $relNode.SetAttribute("Target", "footer1.xml")
    $rels.DocumentElement.AppendChild($relNode) | Out-Null
    $rels.Save($relsPath)
}

$sectPr = $doc.SelectSingleNode("//w:body/w:sectPr", $ns)
if ($null -eq $sectPr) {
    $sectPr = $doc.SelectSingleNode("//w:sectPr", $ns)
}
if ($null -eq $sectPr) {
    throw "No section properties found in document."
}

$footerRef = $sectPr.SelectSingleNode("w:footerReference[@w:type='default']", $ns)
if ($null -eq $footerRef) {
    $footerRef = $doc.CreateElement("w", "footerReference", $wNs)
    $sectPr.PrependChild($footerRef) | Out-Null
}
Set-WAttr $doc $footerRef "type" "default"
$ridAttr = $doc.CreateAttribute("r", "id", $rNs)
$ridAttr.Value = $footerRid
$footerRef.Attributes.SetNamedItem($ridAttr) | Out-Null
$doc.Save($docPath)

$ctPath = Join-Path $WorkDir "[Content_Types].xml"
[xml]$ct = Get-Content -LiteralPath $ctPath -Raw
$hasFooterType = $false
foreach ($override in $ct.Types.Override) {
    if ($override.PartName -eq "/word/footer1.xml") {
        $hasFooterType = $true
    }
}
if (-not $hasFooterType) {
    $overrideNode = $ct.CreateElement("Override", $ctNs)
    $overrideNode.SetAttribute("PartName", "/word/footer1.xml")
    $overrideNode.SetAttribute("ContentType", "application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml")
    $ct.DocumentElement.AppendChild($overrideNode) | Out-Null
    $ct.Save($ctPath)
}

$outDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Skyllx_customized_final.docx"
if (Test-Path -LiteralPath $outDoc) {
    Remove-Item -LiteralPath $outDoc -Force
}
[System.IO.Compression.ZipFile]::CreateFromDirectory($WorkDir, $outDoc)
Get-Item -LiteralPath $outDoc
