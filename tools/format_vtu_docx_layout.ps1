param(
    [string]$SourceDoc = "E:\internship dairy\review 2\review3\Abhishek_D_Internship_Report_Final (1).docx",
    [string]$OutDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_formatted.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_vtu_format_work"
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

$sourceCopy = Join-Path $resolvedWorkDir "source.docx"
$sourceStream = [System.IO.File]::Open($SourceDoc, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
try {
    $targetStream = [System.IO.File]::Open($sourceCopy, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try {
        $sourceStream.CopyTo($targetStream)
    } finally {
        $targetStream.Dispose()
    }
} finally {
    $sourceStream.Dispose()
}

[System.IO.Compression.ZipFile]::ExtractToDirectory($sourceCopy, $resolvedWorkDir)

$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
$rNs = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
$pkgRelNs = "http://schemas.openxmlformats.org/package/2006/relationships"
$ctNs = "http://schemas.openxmlformats.org/package/2006/content-types"
$wpNs = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
$aNs = "http://schemas.openxmlformats.org/drawingml/2006/main"

$docPath = Join-Path $resolvedWorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)
$ns.AddNamespace("r", $rNs)
$ns.AddNamespace("wp", $wpNs)
$ns.AddNamespace("a", $aNs)

function Set-WAttr($xmlDoc, $node, $localName, $value) {
    $attr = $xmlDoc.CreateAttribute("w", $localName, $script:wNs)
    $attr.Value = $value
    $node.Attributes.SetNamedItem($attr) | Out-Null
}

function Set-RAttr($xmlDoc, $node, $localName, $value) {
    $attr = $xmlDoc.CreateAttribute("r", $localName, $script:rNs)
    $attr.Value = $value
    $node.Attributes.SetNamedItem($attr) | Out-Null
}

function Ensure-Child($xmlDoc, $parent, $name) {
    $child = $parent.SelectSingleNode("w:$name", $script:ns)
    if ($null -eq $child) {
        $child = $xmlDoc.CreateElement("w", $name, $script:wNs)
        $parent.AppendChild($child) | Out-Null
    }
    return $child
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

function Get-ParaText($p) {
    return (($p.SelectNodes(".//w:t", $script:ns) | ForEach-Object { $_.InnerText }) -join "")
}

function Has-LayoutContent($p) {
    return $p.SelectNodes(".//w:drawing|.//w:pict|.//w:br|.//w:fldChar|.//w:instrText|.//w:object|.//w:tab|.//w:sectPr", $script:ns).Count -gt 0
}

function Normalize-Paragraph($p) {
    $pPr = Ensure-Child $script:doc $p "pPr"
    $spacing = Ensure-Child $script:doc $pPr "spacing"
    Set-WAttr $script:doc $spacing "before" "0"
    Set-WAttr $script:doc $spacing "after" "120"
    Set-WAttr $script:doc $spacing "line" "276"
    Set-WAttr $script:doc $spacing "lineRule" "auto"

    $ind = $pPr.SelectSingleNode("w:ind", $script:ns)
    if ($null -ne $ind) {
        foreach ($name in @("left", "right", "firstLine", "hanging")) {
            $attr = $ind.Attributes.GetNamedItem($name, $script:wNs)
            if ($null -ne $attr -and [Math]::Abs([int]$attr.Value) -gt 2400) {
                $attr.Value = "0"
            }
        }
    }
}

function Looks-Like-Heading($text) {
    $trimmed = $text.Trim()
    return (
        $trimmed -match "^(CHAPTER|Chapter)\s+\d+" -or
        $trimmed -match "^[0-9]+(\.[0-9]+)*\s+[A-Z][A-Z0-9 ,&()/.-]{3,}$" -or
        $trimmed -in @("CERTIFICATE", "DECLARATION", "ACKNOWLEDGEMENT", "ABSTRACT", "CONTENTS", "LIST OF FIGURES", "LIST OF TABLES", "REFERENCES", "CONCLUSION")
    )
}

function Format-Heading($p, $text) {
    $pPr = Ensure-Child $script:doc $p "pPr"
    $jc = Ensure-Child $script:doc $pPr "jc"
    $trimmed = $text.Trim()
    if ($trimmed -match "^(CHAPTER|Chapter)\s+\d+" -or $trimmed -in @("CERTIFICATE", "DECLARATION", "ACKNOWLEDGEMENT", "ABSTRACT", "CONTENTS", "LIST OF FIGURES", "LIST OF TABLES", "REFERENCES")) {
        Set-WAttr $script:doc $jc "val" "center"
    }
    $spacing = Ensure-Child $script:doc $pPr "spacing"
    Set-WAttr $script:doc $spacing "before" "120"
    Set-WAttr $script:doc $spacing "after" "160"
    Set-WAttr $script:doc $spacing "line" "276"
    Set-WAttr $script:doc $spacing "lineRule" "auto"
    $keepNext = Ensure-Child $script:doc $pPr "keepNext"
    $keepNext.RemoveAllAttributes()

    foreach ($r in @($p.SelectNodes("w:r", $script:ns))) {
        $rPr = Ensure-Child $script:doc $r "rPr"
        Ensure-Child $script:doc $rPr "b" | Out-Null
    }
}

function Remove-Blank-Spacers() {
    $paras = @($script:doc.SelectNodes("//w:body/w:p", $script:ns))
    $removed = 0
    for ($i = $paras.Count - 1; $i -ge 0; $i--) {
        $p = $paras[$i]
        $text = Get-ParaText $p
        if ([string]::IsNullOrWhiteSpace($text) -and -not (Has-LayoutContent $p)) {
            $prev = $p.PreviousSibling
            $next = $p.NextSibling
            $nearTable = (($null -ne $prev -and $prev.LocalName -eq "tbl") -or ($null -ne $next -and $next.LocalName -eq "tbl"))
            if (-not $nearTable) {
                $p.ParentNode.RemoveChild($p) | Out-Null
                $removed++
            }
        }
    }
    return $removed
}

function Set-Section-Layout($sectPr, $index) {
    $pgSz = Ensure-Child-Before $script:doc $sectPr "pgSz" @("pgMar", "cols", "docGrid")
    Set-WAttr $script:doc $pgSz "w" "11906"
    Set-WAttr $script:doc $pgSz "h" "16838"
    $orient = $pgSz.Attributes.GetNamedItem("orient", $script:wNs)
    if ($null -ne $orient) {
        $pgSz.Attributes.Remove($orient)
    }

    $pgMar = Ensure-Child-Before $script:doc $sectPr "pgMar" @("cols", "docGrid")
    Set-WAttr $script:doc $pgMar "top" "1440"
    Set-WAttr $script:doc $pgMar "right" "1440"
    Set-WAttr $script:doc $pgMar "bottom" "1440"
    Set-WAttr $script:doc $pgMar "left" "1440"
    Set-WAttr $script:doc $pgMar "header" "720"
    Set-WAttr $script:doc $pgMar "footer" "720"
    Set-WAttr $script:doc $pgMar "gutter" "0"

    $cols = Ensure-Child-Before $script:doc $sectPr "cols" @("docGrid")
    foreach ($attr in @($cols.Attributes)) {
        $cols.Attributes.Remove($attr) | Out-Null
    }
    foreach ($col in @($cols.SelectNodes("w:col", $script:ns))) {
        $cols.RemoveChild($col) | Out-Null
    }
    Set-WAttr $script:doc $cols "space" "720"

    $pgBorders = Ensure-Child-Before $script:doc $sectPr "pgBorders" @("cols", "docGrid")
    Set-WAttr $script:doc $pgBorders "offsetFrom" "page"
    foreach ($side in @("top", "left", "bottom", "right")) {
        $border = $pgBorders.SelectSingleNode("w:$side", $script:ns)
        if ($null -eq $border) {
            $border = $script:doc.CreateElement("w", $side, $script:wNs)
            $pgBorders.AppendChild($border) | Out-Null
        }
        Set-WAttr $script:doc $border "val" "single"
        Set-WAttr $script:doc $border "sz" "8"
        Set-WAttr $script:doc $border "space" "24"
        Set-WAttr $script:doc $border "color" "000000"
    }

    $pgNumType = Ensure-Child-Before $script:doc $sectPr "pgNumType" @("cols", "docGrid")
    Set-WAttr $script:doc $pgNumType "fmt" "decimal"
    if ($index -eq 0) {
        Set-WAttr $script:doc $pgNumType "start" "1"
    } else {
        $start = $pgNumType.Attributes.GetNamedItem("start", $script:wNs)
        if ($null -ne $start) {
            $pgNumType.Attributes.Remove($start)
        }
    }
}

function Add-Relationship($relsPath, $type, $target) {
    [xml]$rels = Get-Content -LiteralPath $relsPath -Raw
    $existing = $rels.Relationships.Relationship | Where-Object { $_.Target -eq $target }
    if ($existing) {
        return $existing.Id
    }
    $maxId = 0
    foreach ($rel in $rels.Relationships.Relationship) {
        if ($rel.Id -match "^rId(\d+)$") {
            $maxId = [Math]::Max($maxId, [int]$Matches[1])
        }
    }
    $rid = "rId$($maxId + 1)"
    $relNode = $rels.CreateElement("Relationship", $script:pkgRelNs)
    $relNode.SetAttribute("Id", $rid)
    $relNode.SetAttribute("Type", $type)
    $relNode.SetAttribute("Target", $target)
    $rels.DocumentElement.AppendChild($relNode) | Out-Null
    $rels.Save($relsPath)
    return $rid
}

function Ensure-Content-Type($partName, $contentType) {
    $ctPath = Join-Path $script:resolvedWorkDir "[Content_Types].xml"
    [xml]$ct = Get-Content -LiteralPath $ctPath -Raw
    $exists = $false
    foreach ($override in $ct.Types.Override) {
        if ($override.PartName -eq $partName) {
            $exists = $true
            $override.ContentType = $contentType
        }
    }
    if (-not $exists) {
        $overrideNode = $ct.CreateElement("Override", $script:ctNs)
        $overrideNode.SetAttribute("PartName", $partName)
        $overrideNode.SetAttribute("ContentType", $contentType)
        $ct.DocumentElement.AppendChild($overrideNode) | Out-Null
    }
    $ct.Save($ctPath)
}

# Clean duplicate layout-only spacers, then normalize paragraphs.
$removed = Remove-Blank-Spacers
foreach ($p in @($doc.SelectNodes("//w:body/w:p", $ns))) {
    Normalize-Paragraph $p
    $text = Get-ParaText $p
    if (Looks-Like-Heading $text) {
        Format-Heading $p $text
    }
}

# Keep tables within margins and prevent auto-overflow.
foreach ($tbl in @($doc.SelectNodes("//w:tbl", $ns))) {
    $tblPr = Ensure-Child $doc $tbl "tblPr"
    $tblW = Ensure-Child $doc $tblPr "tblW"
    Set-WAttr $doc $tblW "type" "pct"
    Set-WAttr $doc $tblW "w" "5000"
    $tblInd = $tblPr.SelectSingleNode("w:tblInd", $ns)
    if ($null -ne $tblInd) {
        $tblPr.RemoveChild($tblInd) | Out-Null
    }
    $tblLayout = Ensure-Child $doc $tblPr "tblLayout"
    Set-WAttr $doc $tblLayout "type" "autofit"
    foreach ($cell in @($tbl.SelectNodes(".//w:tc", $ns))) {
        $tcPr = Ensure-Child $doc $cell "tcPr"
        $tcMar = Ensure-Child $doc $tcPr "tcMar"
        foreach ($side in @("top", "left", "bottom", "right")) {
            $mar = $tcMar.SelectSingleNode("w:$side", $ns)
            if ($null -eq $mar) {
                $mar = $doc.CreateElement("w", $side, $wNs)
                $tcMar.AppendChild($mar) | Out-Null
            }
            Set-WAttr $doc $mar "w" "80"
            Set-WAttr $doc $mar "type" "dxa"
        }
    }
}

# Cap inline/anchored drawing widths to the printable A4 width for one-inch margins.
$maxImageCx = 5943600
foreach ($extent in @($doc.SelectNodes("//wp:inline/wp:extent|//wp:anchor/wp:extent", $ns))) {
    $cx = [Int64]$extent.GetAttribute("cx")
    $cy = [Int64]$extent.GetAttribute("cy")
    if ($cx -gt $maxImageCx -and $cx -gt 0 -and $cy -gt 0) {
        $newCy = [Math]::Round($cy * ($maxImageCx / $cx))
        $extent.SetAttribute("cx", [string]$maxImageCx)
        $extent.SetAttribute("cy", [string][Int64]$newCy)
        $graphicExtent = $extent.ParentNode.SelectSingleNode(".//a:ext", $ns)
        if ($null -ne $graphicExtent) {
            $graphicExtent.SetAttribute("cx", [string]$maxImageCx)
            $graphicExtent.SetAttribute("cy", [string][Int64]$newCy)
        }
    }
}

# Create one clean footer part for continuous, centered page numbering.
$footerXml = @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="$wNs" xmlns:r="$rNs">
  <w:p>
    <w:pPr>
      <w:pStyle w:val="Footer"/>
      <w:jc w:val="center"/>
      <w:pBdr>
        <w:top w:val="single" w:sz="6" w:space="1" w:color="000000"/>
      </w:pBdr>
      <w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/>
    </w:pPr>
    <w:r><w:fldChar w:fldCharType="begin"/></w:r>
    <w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>
    <w:r><w:fldChar w:fldCharType="separate"/></w:r>
    <w:r><w:t>1</w:t></w:r>
    <w:r><w:fldChar w:fldCharType="end"/></w:r>
  </w:p>
</w:ftr>
"@
$footerPath = Join-Path $resolvedWorkDir "word\footer_vtu_clean.xml"
Set-Content -LiteralPath $footerPath -Value $footerXml -Encoding UTF8
Ensure-Content-Type "/word/footer_vtu_clean.xml" "application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"
$footerRid = Add-Relationship (Join-Path $resolvedWorkDir "word\_rels\document.xml.rels") "http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" "footer_vtu_clean.xml"

$sections = @($doc.SelectNodes("//w:sectPr", $ns))
for ($i = 0; $i -lt $sections.Count; $i++) {
    $sectPr = $sections[$i]
    Set-Section-Layout $sectPr $i
    foreach ($footerRef in @($sectPr.SelectNodes("w:footerReference", $ns))) {
        $sectPr.RemoveChild($footerRef) | Out-Null
    }
    $newFooterRef = $doc.CreateElement("w", "footerReference", $wNs)
    Set-WAttr $doc $newFooterRef "type" "default"
    Set-RAttr $doc $newFooterRef "id" $footerRid
    $firstChild = $sectPr.FirstChild
    if ($null -ne $firstChild) {
        $sectPr.InsertBefore($newFooterRef, $firstChild) | Out-Null
    } else {
        $sectPr.AppendChild($newFooterRef) | Out-Null
    }
}

$doc.Save($docPath)

if (Test-Path -LiteralPath $resolvedOutDoc) {
    Remove-Item -LiteralPath $resolvedOutDoc -Force
}
if (Test-Path -LiteralPath $sourceCopy) {
    Remove-Item -LiteralPath $sourceCopy -Force
}
[System.IO.Compression.ZipFile]::CreateFromDirectory($resolvedWorkDir, $resolvedOutDoc)

Write-Output "Created: $resolvedOutDoc"
Write-Output "Removed layout-only blank paragraphs: $removed"
