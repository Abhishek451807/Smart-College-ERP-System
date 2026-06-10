param(
    [string]$TargetDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_formatted.docx",
    [string]$ReferenceDoc = "E:\internship dairy\review 2\review3\sourav report.docx",
    [string]$OutDoc = "E:\Smart College-ERP\Abhishek_D_Internship_Report_Final_reference_design.docx",
    [string]$WorkDir = "E:\Smart College-ERP\docx_reference_design_work",
    [string]$RefDir = "E:\Smart College-ERP\docx_reference_design_ref"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$workspace = [System.IO.Path]::GetFullPath("E:\Smart College-ERP")
$resolvedWorkDir = [System.IO.Path]::GetFullPath($WorkDir)
$resolvedRefDir = [System.IO.Path]::GetFullPath($RefDir)
$resolvedOutDoc = [System.IO.Path]::GetFullPath($OutDoc)
foreach ($path in @($resolvedWorkDir, $resolvedRefDir, $resolvedOutDoc)) {
    if (-not $path.StartsWith($workspace, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Path must stay inside workspace: $path"
    }
}

foreach ($dir in @($resolvedWorkDir, $resolvedRefDir)) {
    if (Test-Path -LiteralPath $dir) {
        Remove-Item -LiteralPath $dir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $dir | Out-Null
}

function Copy-LockedDoc($source, $destination) {
    $sourceStream = [System.IO.File]::Open($source, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        $targetStream = [System.IO.File]::Open($destination, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        try {
            $sourceStream.CopyTo($targetStream)
        } finally {
            $targetStream.Dispose()
        }
    } finally {
        $sourceStream.Dispose()
    }
}

$targetCopy = Join-Path $resolvedWorkDir "source.docx"
$refCopy = Join-Path $resolvedRefDir "reference.docx"
Copy-LockedDoc $TargetDoc $targetCopy
Copy-LockedDoc $ReferenceDoc $refCopy
[System.IO.Compression.ZipFile]::ExtractToDirectory($targetCopy, $resolvedWorkDir)
[System.IO.Compression.ZipFile]::ExtractToDirectory($refCopy, $resolvedRefDir)
Remove-Item -LiteralPath $targetCopy -Force
Remove-Item -LiteralPath $refCopy -Force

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

Copy-Item -LiteralPath (Join-Path $resolvedRefDir "word\header1.xml") -Destination (Join-Path $resolvedWorkDir "word\header_reference_design.xml") -Force
Copy-Item -LiteralPath (Join-Path $resolvedRefDir "word\footer5.xml") -Destination (Join-Path $resolvedWorkDir "word\footer_reference_design.xml") -Force
Ensure-Content-Type "/word/header_reference_design.xml" "application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"
Ensure-Content-Type "/word/footer_reference_design.xml" "application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"

$relsPath = Join-Path $resolvedWorkDir "word\_rels\document.xml.rels"
$headerRid = Add-Relationship $relsPath "http://schemas.openxmlformats.org/officeDocument/2006/relationships/header" "header_reference_design.xml"
$footerRid = Add-Relationship $relsPath "http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" "footer_reference_design.xml"

$sections = @($doc.SelectNodes("//w:sectPr", $ns))
for ($i = 0; $i -lt $sections.Count; $i++) {
    $sectPr = $sections[$i]

    foreach ($ref in @($sectPr.SelectNodes("w:headerReference|w:footerReference", $ns))) {
        $sectPr.RemoveChild($ref) | Out-Null
    }

    # Keep a stable A4 layout, but use the reference's visible page border pattern.
    $pgSz = Ensure-Child-Before $doc $sectPr "pgSz" @("pgMar", "pgBorders", "cols", "docGrid")
    Set-WAttr $doc $pgSz "w" "11906"
    Set-WAttr $doc $pgSz "h" "16838"

    $pgMar = Ensure-Child-Before $doc $sectPr "pgMar" @("pgBorders", "cols", "docGrid")
    Set-WAttr $doc $pgMar "top" "820"
    Set-WAttr $doc $pgMar "right" "992"
    Set-WAttr $doc $pgMar "bottom" "1420"
    Set-WAttr $doc $pgMar "left" "1275"
    Set-WAttr $doc $pgMar "header" "262"
    Set-WAttr $doc $pgMar "footer" "1226"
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

    # The reference design's header/footer belongs to the report body, not the cover/front-matter pages.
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
