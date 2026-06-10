param(
    [string]$TargetDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_formatted.docx",
    [string]$OutDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_safe_reference_style.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_safe_reference_style_work"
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
$sourceStream = [System.IO.File]::Open($TargetDoc, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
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
$rNs = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
$pkgRelNs = "http://schemas.openxmlformats.org/package/2006/relationships"
$ctNs = "http://schemas.openxmlformats.org/package/2006/content-types"

$docPath = Join-Path $resolvedWorkDir "word\document.xml"
[xml]$doc = Get-Content -LiteralPath $docPath -Raw
$ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
$ns.AddNamespace("w", $wNs)
$ns.AddNamespace("r", $rNs)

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

$headerXml = @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:hdr xmlns:w="$wNs" xmlns:r="$rNs">
  <w:p>
    <w:pPr>
      <w:pStyle w:val="Header"/>
      <w:jc w:val="right"/>
      <w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/>
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:color w:val="808080"/>
        <w:sz w:val="20"/>
        <w:szCs w:val="20"/>
      </w:rPr>
      <w:t>Python Full Stack With AI</w:t>
    </w:r>
  </w:p>
</w:hdr>
"@

$footerXml = @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="$wNs" xmlns:r="$rNs">
  <w:p>
    <w:pPr>
      <w:pStyle w:val="Footer"/>
      <w:tabs>
        <w:tab w:val="right" w:pos="9360"/>
      </w:tabs>
      <w:pBdr>
        <w:top w:val="single" w:sz="6" w:space="1" w:color="808080"/>
      </w:pBdr>
      <w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/>
    </w:pPr>
    <w:r>
      <w:rPr>
        <w:color w:val="808080"/>
        <w:sz w:val="16"/>
        <w:szCs w:val="16"/>
      </w:rPr>
      <w:t>DEPARTMENT OF CSE (AI &amp; ML), MITE, MOODABIDRI</w:t>
    </w:r>
    <w:r><w:tab/></w:r>
    <w:r><w:rPr><w:color w:val="808080"/><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r>
    <w:r><w:rPr><w:color w:val="808080"/><w:sz w:val="18"/></w:rPr><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>
    <w:r><w:rPr><w:color w:val="808080"/><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="separate"/></w:r>
    <w:r><w:rPr><w:color w:val="808080"/><w:sz w:val="18"/></w:rPr><w:t>1</w:t></w:r>
    <w:r><w:rPr><w:color w:val="808080"/><w:sz w:val="18"/></w:rPr><w:fldChar w:fldCharType="end"/></w:r>
  </w:p>
</w:ftr>
"@

Set-Content -LiteralPath (Join-Path $resolvedWorkDir "word\header_safe_reference.xml") -Value $headerXml -Encoding UTF8
Set-Content -LiteralPath (Join-Path $resolvedWorkDir "word\footer_safe_reference.xml") -Value $footerXml -Encoding UTF8
Ensure-Content-Type "/word/header_safe_reference.xml" "application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"
Ensure-Content-Type "/word/footer_safe_reference.xml" "application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"

$relsPath = Join-Path $resolvedWorkDir "word\_rels\document.xml.rels"
$headerRid = Add-Relationship $relsPath "http://schemas.openxmlformats.org/officeDocument/2006/relationships/header" "header_safe_reference.xml"
$footerRid = Add-Relationship $relsPath "http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" "footer_safe_reference.xml"

$sections = @($doc.SelectNodes("//w:sectPr", $ns))
for ($i = 0; $i -lt $sections.Count; $i++) {
    $sectPr = $sections[$i]
    foreach ($ref in @($sectPr.SelectNodes("w:headerReference|w:footerReference", $ns))) {
        $sectPr.RemoveChild($ref) | Out-Null
    }

    $pgSz = Ensure-Child-Before $doc $sectPr "pgSz" @("pgMar", "pgBorders", "cols", "docGrid")
    Set-WAttr $doc $pgSz "w" "11906"
    Set-WAttr $doc $pgSz "h" "16838"

    $pgMar = Ensure-Child-Before $doc $sectPr "pgMar" @("pgBorders", "cols", "docGrid")
    Set-WAttr $doc $pgMar "top" "900"
    Set-WAttr $doc $pgMar "right" "1134"
    Set-WAttr $doc $pgMar "bottom" "1440"
    Set-WAttr $doc $pgMar "left" "1275"
    Set-WAttr $doc $pgMar "header" "360"
    Set-WAttr $doc $pgMar "footer" "720"
    Set-WAttr $doc $pgMar "gutter" "0"

    $pgBorders = Ensure-Child-Before $doc $sectPr "pgBorders" @("cols", "docGrid")
    Set-WAttr $doc $pgBorders "offsetFrom" "page"
    foreach ($side in @("top", "left", "bottom", "right")) {
        $border = $pgBorders.SelectSingleNode("w:$side", $ns)
        if ($null -eq $border) {
            $border = $doc.CreateElement("w", $side, $wNs)
            $pgBorders.AppendChild($border) | Out-Null
        }
        Set-WAttr $doc $border "val" "single"
        Set-WAttr $doc $border "sz" "8"
        Set-WAttr $doc $border "space" "24"
        Set-WAttr $doc $border "color" "000000"
    }

    $pgNumType = Ensure-Child-Before $doc $sectPr "pgNumType" @("cols", "docGrid")
    Set-WAttr $doc $pgNumType "fmt" "decimal"
    $startAttr = $pgNumType.Attributes.GetNamedItem("start", $wNs)
    if ($i -eq 0) {
        Set-WAttr $doc $pgNumType "start" "1"
    } elseif ($null -ne $startAttr) {
        $pgNumType.Attributes.Remove($startAttr)
    }

    if ($i -ge 15) {
        $headerRef = $doc.CreateElement("w", "headerReference", $wNs)
        Set-WAttr $doc $headerRef "type" "default"
        Set-RAttr $doc $headerRef "id" $headerRid
        $sectPr.InsertBefore($headerRef, $sectPr.FirstChild) | Out-Null

        $footerRef = $doc.CreateElement("w", "footerReference", $wNs)
        Set-WAttr $doc $footerRef "type" "default"
        Set-RAttr $doc $footerRef "id" $footerRid
        $sectPr.InsertAfter($footerRef, $headerRef) | Out-Null
    }
}

$doc.Save($docPath)

if (Test-Path -LiteralPath $resolvedOutDoc) {
    Remove-Item -LiteralPath $resolvedOutDoc -Force
}
[System.IO.Compression.ZipFile]::CreateFromDirectory($resolvedWorkDir, $resolvedOutDoc)
Write-Output "Created: $resolvedOutDoc"
