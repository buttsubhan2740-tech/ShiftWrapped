<#
  Converts an EOD Markdown report into clean, readable plain text (.txt).
  Strips markdown (#, **, *, `, links), normalizes fancy punctuation/emoji to plain ASCII, and
  lays out headings with underlines and bullets with dashes - so the report reads cleanly in
  Notepad, email, or on a phone. Source is pure ASCII (uses char codes) to avoid encoding bugs.

  Usage: powershell -File md-to-txt.ps1 -In "report.md" -Out "report.txt"
#>
param([Parameter(Mandatory)][string]$In, [Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'

$lines = Get-Content -Path $In -Encoding UTF8
$res = New-Object System.Collections.Generic.List[string]

function Clean([string]$s) {
  $s = $s -replace '\*\*(.+?)\*\*', '$1'                  # bold
  $s = $s -replace '(?<!\*)\*(?!\*)(.+?)\*', '$1'         # italic
  $s = $s -replace '`(.+?)`', '$1'                        # inline code
  $s = $s -replace '\[([^\]]+)\]\(([^)]+)\)', '$1 ($2)'   # links -> text (url)
  # Normalize unicode punctuation to ASCII (first arg cast to [string] to force string overload)
  $em=[string][char]0x2014; $en=[string][char]0x2013; $arrow=[string][char]0x2192
  $mid=[string][char]0x00B7; $ell=[string][char]0x2026; $bul=[string][char]0x2022
  $ldq=[string][char]0x201C; $rdq=[string][char]0x201D; $lsq=[string][char]0x2018; $rsq=[string][char]0x2019
  $red=[char]::ConvertFromUtf32(0x1F534)
  $s = $s.Replace($em,'-').Replace($en,'-').Replace($arrow,'->').Replace($mid,'|').Replace($ell,'...')
  $s = $s.Replace($bul,'-').Replace($ldq,'"').Replace($rdq,'"').Replace($lsq,"'").Replace($rsq,"'")
  $s = $s.Replace($red,'[PRIORITY] ')
  $s = [Regex]::Replace($s, '[^\x09\x20-\x7E]', '')              # strip remaining non-ASCII
  $s = $s -replace ' {2,}', ' '
  return $s.TrimEnd()
}

foreach ($line in $lines) {
  if ($line -match '^#\s+(.*)') {
    $t = (Clean $Matches[1]).Trim()
    $res.Add($t.ToUpper()); $res.Add('=' * [Math]::Max(12, [Math]::Min(74, $t.Length)))
  }
  elseif ($line -match '^##\s+(.*)') {
    $t = (Clean $Matches[1]).Trim()
    $res.Add(''); $res.Add($t); $res.Add('-' * [Math]::Max(8, [Math]::Min(74, $t.Length)))
  }
  elseif ($line -match '^###\s+(.*)') {
    $res.Add(''); $res.Add(((Clean $Matches[1]).Trim()) + ':')
  }
  elseif ($line -match '^\s*[-*]\s+(.*)') {
    $res.Add('  - ' + (Clean $Matches[1]).Trim())
  }
  elseif ($line -match '^\s*>\s?(.*)') {
    $res.Add('    ' + (Clean $Matches[1]).Trim())
  }
  else { $res.Add((Clean $line)) }
}

$res | Set-Content -Path $Out -Encoding UTF8
"Wrote $Out"
