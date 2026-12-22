# Riverstrap: zmienia widoczna nazwe Fishstrap -> Riverstrap
# Poloz ten plik w glownym folderze repo (obok folderu Bloxstrap) i uruchom.
$ErrorActionPreference = 'Stop'

$root = Join-Path $PSScriptRoot 'Bloxstrap'
if (-not (Test-Path (Join-Path $root 'Bloxstrap.csproj'))) {
    throw 'Nie widze Bloxstrap/Bloxstrap.csproj. Poloz skrypt obok folderu Bloxstrap.'
}

$script:changed = 0

function Edit-File([string]$path, [scriptblock]$transform) {
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF

    $old = [System.IO.File]::ReadAllText($path)
    $new = & $transform $old

    if ($new -cne $old) {
        [System.IO.File]::WriteAllText($path, $new, (New-Object System.Text.UTF8Encoding($hasBom)))
        Write-Host "Zmieniono: $path"
        $script:changed++
    }
}

# 1. Teksty interfejsu we wszystkich jezykach (tylko wartosci, nazwy kluczy zostaja)
Get-ChildItem (Join-Path $root 'Resources') -Filter 'Strings*.resx' | ForEach-Object {
    Edit-File $_.FullName {
        param($text)
        [regex]::Replace($text, '(?s)<value>.*?</value>', { param($m) $m.Value.Replace('Fishstrap', 'Riverstrap') })
    }
}

# 2. Tytuly okien i napisy w XAML (strona licencji zostaje: to podziekowania i licencja Fishstrapa)
Get-ChildItem (Join-Path $root 'UI') -Recurse -Filter '*.xaml' |
    Where-Object { $_.Name -ne 'LicensesPage.xaml' } |
    ForEach-Object {
        Edit-File $_.FullName {
            param($text)
            $text -creplace '\b(Title|Text|PlaceholderText)="Fishstrap"', '$1="Riverstrap"'
        }
    }

# 3. Pojedyncze miejsca: nazwa pliku .exe, ikona w zasobniku, okno terminala, styl okna
$edits = @(
    @('Bloxstrap.csproj', '<AssemblyName>Fishstrap</AssemblyName>', '<AssemblyName>Riverstrap</AssemblyName>'),
    @('UI/NotifyIconWrapper.cs', 'Text = "Fishstrap"', 'Text = "Riverstrap"'),
    @('UI/ViewModels/Bootstrapper/TerminalDialogViewModel.cs', './Fishstrap.exe', './Riverstrap.exe'),
    @('Enums/BootstrapperStyle.cs', 'StaticName = "Fishstrap"', 'StaticName = "Riverstrap"')
)

foreach ($edit in $edits) {
    $from = $edit[1]
    $to = $edit[2]
    Edit-File (Join-Path $root $edit[0]) { param($text) $text.Replace($from, $to) }
}

Write-Host "Gotowe. Zmienionych plikow: $script:changed"