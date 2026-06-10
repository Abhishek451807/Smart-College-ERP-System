param(
    [string]$OriginalDir = "E:\Smart College-ERP\docx_layout_inspect",
    [string]$FormattedDir = "E:\Smart College-ERP\docx_formatted_inspect"
)

$ErrorActionPreference = "Stop"
$wNs = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"

function Get-BodyText($documentPath) {
    [xml]$doc = Get-Content -LiteralPath $documentPath -Raw
    $ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
    $ns.AddNamespace("w", $wNs)
    return (($doc.SelectNodes("//w:body//w:t", $ns) | ForEach-Object { $_.InnerText }) -join "")
}

$originalText = Get-BodyText (Join-Path $OriginalDir "word\document.xml")
$formattedText = Get-BodyText (Join-Path $FormattedDir "word\document.xml")

Write-Output "Original body text length: $($originalText.Length)"
Write-Output "Formatted body text length: $($formattedText.Length)"
Write-Output "Body text identical: $($originalText -eq $formattedText)"

if ($originalText -ne $formattedText) {
    $limit = [Math]::Min($originalText.Length, $formattedText.Length)
    for ($i = 0; $i -lt $limit; $i++) {
        if ($originalText[$i] -ne $formattedText[$i]) {
            Write-Output "First mismatch index: $i"
            Write-Output "Original around mismatch: $($originalText.Substring([Math]::Max(0, $i - 60), [Math]::Min(120, $originalText.Length - [Math]::Max(0, $i - 60))))"
            Write-Output "Formatted around mismatch: $($formattedText.Substring([Math]::Max(0, $i - 60), [Math]::Min(120, $formattedText.Length - [Math]::Max(0, $i - 60))))"
            break
        }
    }
}
