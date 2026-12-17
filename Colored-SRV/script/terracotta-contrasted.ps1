# theme-terracotta-contrasted.ps1 - "Terracotta Contrasted" kawaii theme for PowerShell (Windows Server Core)
#
# Run it once:        powershell -ExecutionPolicy Bypass -File .\theme-terracotta-contrasted.ps1
# Then open a window:  start powershell
#
# Pure ASCII on purpose: every special symbol is built with [char], so
# Windows PowerShell 5.1 never mangles it, whatever the file encoding.

$ErrorActionPreference = 'Stop'

# =====================================================================
#  Theme: Terracotta Contrasted   (change the hex codes here to tweak it)
# =====================================================================
$ThemeName = 'Terracotta Contrasted'
$Theme = [ordered]@{
    Bg        = '#1F1714'   # background
    Frame     = '#6C7F94'   # box border, prompt lines
    Heart     = '#EE7A5E'   # hearts, wings, keywords
    User      = '#F6AE8E'   # user name, >
    Text      = '#F2E6D3'   # main text, bunny
    Date      = '#A9C0DA'   # date in the banner
    Info      = '#B8A58A'   # @machine, PS version
    Path      = '#A3D9B1'   # current folder
    Deco      = '#C27455'   # sparkles, flourishes, errors
    Command   = '#F6AE8E'   # commands you type
    Parameter = '#A9C0DA'   # -Parameters, types
    String    = '#BFDE9C'   # "strings"
    Variable  = '#F2CB7A'   # $variables, numbers
    Operator  = '#F2E6D3'   # | = -like ...
    Comment   = '#7F7064'   # # comments
}

# =====================================================================
#  Color helpers
# =====================================================================
function ConvertFrom-Hex([string]$Hex) {
    $h = $Hex.TrimStart('#')
    @([Convert]::ToInt32($h.Substring(0, 2), 16),
      [Convert]::ToInt32($h.Substring(2, 2), 16),
      [Convert]::ToInt32($h.Substring(4, 2), 16))
}

# Moves color A toward color B by Amount (0 = A, 1 = B)
function Get-Blend([string]$From, [string]$To, [double]$Amount) {
    $x = ConvertFrom-Hex $From; $y = ConvertFrom-Hex $To
    $c = foreach ($i in 0..2) { [int][Math]::Round($x[$i] + ($y[$i] - $x[$i]) * $Amount) }
    '#{0:X2}{1:X2}{2:X2}' -f $c[0], $c[1], $c[2]
}

# conhost stores colors as a DWORD laid out 0x00BBGGRR
function ConvertTo-ConsoleColor([string]$Hex) {
    $c = ConvertFrom-Hex $Hex
    ($c[2] -shl 16) -bor ($c[1] -shl 8) -bor $c[0]
}


# =====================================================================
#  1. Console palette (conhost, stored in the registry)
# =====================================================================
$consolePalette = @(
    $Theme.Bg,                                # 00 Black       -> background
    (Get-Blend $Theme.Frame $Theme.Bg 0.35),  # 01 DarkBlue
    (Get-Blend $Theme.String $Theme.Bg 0.30), # 02 DarkGreen
    (Get-Blend $Theme.Path  $Theme.Bg 0.30),  # 03 DarkCyan
    (Get-Blend $Theme.Deco  $Theme.Bg 0.30),  # 04 DarkRed
    (Get-Blend $Theme.Heart $Theme.Bg 0.30),  # 05 DarkMagenta
    (Get-Blend $Theme.User  $Theme.Bg 0.30),  # 06 DarkYellow
    (Get-Blend $Theme.Text  $Theme.Bg 0.20),  # 07 Gray
    $Theme.Comment,                           # 08 DarkGray
    $Theme.Frame,                             # 09 Blue
    $Theme.String,                            # 10 Green
    $Theme.Path,                              # 11 Cyan
    $Theme.Deco,                              # 12 Red         -> errors
    $Theme.Heart,                             # 13 Magenta
    $Theme.User,                              # 14 Yellow      -> warnings
    $Theme.Text                               # 15 White       -> text
)

$consoleKeys = @(
    'HKCU:\Console',
    'HKCU:\Console\%SystemRoot%_System32_WindowsPowerShell_v1.0_powershell.exe',
    'HKCU:\Console\%SystemRoot%_SysWOW64_WindowsPowerShell_v1.0_powershell.exe'
)

function Set-ConsoleValue([string]$Key, [string]$Name, $Value, [string]$Type = 'DWord') {
    New-ItemProperty -Path $Key -Name $Name -PropertyType $Type -Value $Value -Force | Out-Null
}

foreach ($key in $consoleKeys) {
    if (-not (Test-Path $key)) { New-Item -Path $key | Out-Null }
    for ($i = 0; $i -lt 16; $i++) {
        Set-ConsoleValue $key ('ColorTable{0:D2}' -f $i) (ConvertTo-ConsoleColor $consolePalette[$i])
    }
    Set-ConsoleValue $key 'ScreenColors' 0x0F                 # background 0, text 15
    Set-ConsoleValue $key 'PopupColors'  0xF0                 # text-colored popup, background-colored text
    Set-ConsoleValue $key 'FaceName'     'Consolas' 'String'
    Set-ConsoleValue $key 'FontFamily'   0x36
    Set-ConsoleValue $key 'FontWeight'   400
    Set-ConsoleValue $key 'FontSize'     0x00120000           # 18 px
}

# Turn on ANSI escape sequences (24-bit colors) in every console
Set-ConsoleValue 'HKCU:\Console' 'VirtualTerminalLevel' 1

# =====================================================================
#  2. PowerShell profile: colors, prompt and welcome banner
# =====================================================================

# The theme colors are written into the profile as RGB values
$paletteLines = foreach ($name in $Theme.Keys) {
    $c = ConvertFrom-Hex $Theme[$name]
    '    {0,-9} = @({1,3}, {2,3}, {3,3})   # {4}' -f $name, $c[0], $c[1], $c[2], $Theme[$name]
}
$profileHeader = "# ---- Kawaii profile: $ThemeName (generated by theme-terracotta-contrasted.ps1) ----`r`n" +
                 "`$Palette = @{`r`n" + ($paletteLines -join "`r`n") + "`r`n}`r`n"

$profileBody = @'

# ---------- Symbols (only ones the Consolas font can draw) ----------
# Kept in a table so the names never clash: PowerShell variable names
# ignore case, so $Ea and $ea would be the same variable.
$Sym = @{
    Heart   = [char]0x2665   # heart
    Note    = [char]0x266A   # music note
    Dot     = [char]0x00B7   # middle dot
    Degree  = [char]0x00B0   # tiny circle
    Ring    = [char]0x02DA   # raised ring
    LowPlus = [char]0x208A   # subscript plus
    Plus    = [char]0x02D6   # small plus
    WingL   = [char]0x029A   # left wing
    WingR   = [char]0x025E   # right wing
    Eye     = [char]0x1D54   # happy closed eye
    Mouth   = [char]0x1D55   # little mouth
    Blush   = [char]0x02F6   # rosy cheek
    Ear     = [char]0x2229   # bunny ear
    Omega   = [char]0x03C9   # sad mouth
    DecoL   = "$([char]0x02D7)$([char]0x02CF)$([char]0x02CB)"   # left flourish
    DecoR   = "$([char]0x02CE)$([char]0x02CA)$([char]0x02D7)"   # right flourish
    TL = [char]0x256D; TR = [char]0x256E; BL = [char]0x2570; BR = [char]0x256F  # rounded corners
    HLine = [char]0x2500; VLine = [char]0x2502
}
$Sym.Wings   = "$($Sym.WingL)$($Sym.Heart)$($Sym.WingR)"                              # wing-heart-wing
$Sym.Face    = "($($Sym.Blush)$($Sym.Eye) $($Sym.Mouth) $($Sym.Eye)$($Sym.Blush))"   # happy face
$Sym.SadFace = "($($Sym.Blush);$($Sym.Omega);$($Sym.Blush))"                         # sad face
$Sym.Sparkle = "$($Sym.LowPlus)$($Sym.Ring)"                                          # tiny sparkle

# ---------- Colors ----------
$Esc   = [char]27
$Reset = "$Esc[0m"
function Get-Rgb([int]$r, [int]$g, [int]$b) { "$Esc[38;2;${r};${g};${b}m" }
function hue([string]$Name) {
    switch ($Name) {
        'B'     { return "$Esc[1m" }   # bold
        'R'     { return $Reset }      # reset
        default { $v = $Palette[$Name]; Get-Rgb $v[0] $v[1] $v[2] }
    }
}

# Text colored as a gradient, letter by letter
function Get-Gradient([string]$Text, [string]$From = 'Heart', [string]$To = 'Deco') {
    $a = $Palette[$From]; $b = $Palette[$To]
    $n = [Math]::Max($Text.Length - 1, 1)
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $t = $i / $n
        [void]$sb.Append((Get-Rgb ($a[0] + ($b[0] - $a[0]) * $t) ($a[1] + ($b[1] - $a[1]) * $t) ($a[2] + ($b[2] - $a[2]) * $t)))
        [void]$sb.Append($Text[$i])
    }
    [void]$sb.Append($Reset)
    $sb.ToString()
}

# Tiny markup:  {Heart}text -> colored,  {B} -> bold,  {R} -> reset,  [[text]] -> gradient
function Remove-Markup([string]$s) { ($s -replace '\[\[|\]\]', '') -replace '\{\w+\}', '' }
function Format-Markup([string]$s) {
    $s = [regex]::Replace($s, '\[\[(.*?)\]\]', { param($m) Get-Gradient $m.Groups[1].Value })
    [regex]::Replace($s, '\{(\w+)\}', { param($m) hue $m.Groups[1].Value })
}

# ---------- Rounded box ----------
$BoxWidth = 52
function Write-BoxEdge([string]$Left, [string]$Right) {
    Write-Host ('  ' + (hue Frame) + $Left + ([string]$Sym.HLine * $BoxWidth) + $Right + $Reset)
}
function Write-BoxLine([string]$Markup = '', [switch]$Center) {
    $len = (Remove-Markup $Markup).Length
    if ($Center) {
        $left = [Math]::Max(0, [int][Math]::Floor(($BoxWidth - $len) / 2))
        $Markup = (' ' * $left) + $Markup
        $len += $left
    }
    $pad = ' ' * [Math]::Max(0, $BoxWidth - $len)
    Write-Host ('  ' + (hue Frame) + $Sym.VLine + $Reset + (Format-Markup $Markup) + $Reset + $pad + (hue Frame) + $Sym.VLine + $Reset)
}

# ---------- Colors while typing ----------
try {
    Set-PSReadLineOption -Colors @{
        Default            = (hue Text)
        Command            = (hue Command)
        Parameter          = (hue Parameter)
        String             = (hue String)
        Operator           = (hue Operator)
        Variable           = (hue Variable)
        Number             = (hue Variable)
        Keyword            = (hue Heart)
        Type               = (hue Parameter)
        Member             = (hue Text)
        Comment            = (hue Comment)
        ContinuationPrompt = (hue Frame)
    }
} catch { }

# ---------- Error / warning colors (console colors 12 and 14) ----------
$Host.PrivateData.ErrorForegroundColor   = 'Red'
$Host.PrivateData.ErrorBackgroundColor   = 'Black'
$Host.PrivateData.WarningForegroundColor = 'Yellow'
$Host.PrivateData.WarningBackgroundColor = 'Black'
$Host.PrivateData.VerboseForegroundColor = 'Cyan'
$Host.PrivateData.VerboseBackgroundColor = 'Black'

$Host.UI.RawUI.WindowTitle = "$($Sym.Wings) $env:COMPUTERNAME $($Sym.Wings)"

# ---------- Prompt: the bunny smiles, or cries if the last command failed ----------
function prompt {
    $ok   = $?
    $path = $PWD.Path.Replace($HOME, '~')
    $mood = if ($ok) { (hue Text) + $Sym.Face } else { (hue Deco) + $Sym.SadFace }
    "`n" +
    (hue Frame) + $Sym.TL + $Sym.HLine + ' ' + (hue Heart) + $Sym.Wings + ' ' +
    "$Esc[1m" + (hue User) + $env:USERNAME + $Reset + (hue Info) + '@' + $env:COMPUTERNAME + ' ' +
    (hue Frame) + $Sym.Dot + ' ' + (hue Path) + $path + $Reset + "`n" +
    (hue Frame) + $Sym.BL + $Sym.HLine + $mood + ' ' + (hue Heart) + $Sym.Note + (hue User) + ' >' + $Reset + ' '
}

# ---------- Welcome banner (type "kawaii" to show it again) ----------
function Show-Kawaii {
    $en  = [Globalization.CultureInfo]'en-US'
    $now = Get-Date
    $greeting = if     ($now.Hour -lt 5)  { 'Sweet dreams' }
                elseif ($now.Hour -lt 12) { 'Good morning' }
                elseif ($now.Hour -lt 18) { 'Good afternoon' }
                else                      { 'Good evening' }
    $date = $now.ToString('dddd, MMMM d', $en)
    $time = $now.ToString('HH:mm')

    $uptime = $null
    try { $uptime = $now - (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch { }
    $uptimeText = if     ($null -eq $uptime)  { '?' }
                  elseif ($uptime.Days -gt 0) { '{0}d {1}h' -f $uptime.Days, $uptime.Hours }
                  else                        { '{0}h {1}m' -f $uptime.Hours, $uptime.Minutes }

    $messages = @(
        "You've got this, as always",
        "A cup of tea and off we go",
        "No bug would dare come near you",
        "Breathe, everything will be fine",
        "Today, you're going to crush it",
        "The servers love you so much",
        "Don't forget to drink some water",
        "One little step at a time"
    )
    $message = Get-Random -InputObject $messages
    $psVer   = '{0}.{1}' -f $PSVersionTable.PSVersion.Major, $PSVersionTable.PSVersion.Minor

    # The bunny: 3 lines, 13 characters each (keep that width to stay aligned)
    $bunny1 = "    $($Sym.Ear)   $($Sym.Ear)    "
    $bunny2 = "  $($Sym.Face)  "
    $bunny3 = "   $($Sym.Sparkle){Heart}$($Sym.Wings){Deco}$($Sym.Ring)$($Sym.LowPlus)   "

    $r = $Sym.Ring; $p = $Sym.LowPlus; $d = $Sym.Dot
    $divider = ("$r$p$d " * 10).TrimEnd()
    $title   = "{Deco}$p$r $($Sym.Plus) $($Sym.Degree) {Heart}$($Sym.Wings) {Deco}$($Sym.Note) {Heart}$($Sym.Wings) {Deco}$($Sym.Degree) $($Sym.Plus) $r$p"

    Clear-Host
    Write-Host ''
    Write-Host ((' ' * 46) + (Format-Markup "{Deco}$r$p$d {Heart}$($Sym.Heart) {Deco}$d$p$r"))
    Write-BoxEdge $Sym.TL $Sym.TR
    Write-BoxLine
    Write-BoxLine $title -Center
    Write-BoxLine
    Write-BoxLine " {Text}$bunny1 {Text}$greeting, {B}{User}$env:USERNAME{R} {Heart}$($Sym.Heart)"
    Write-BoxLine " {Text}$bunny2 {Date}$date $d $time"
    Write-BoxLine " {Deco}$bunny3 {Info}PS $psVer $d up for $uptimeText"
    Write-BoxLine
    Write-BoxLine "{Deco}$divider" -Center
    Write-BoxLine "{Deco}$($Sym.DecoL) {B}{Text}$message{R} {Deco}$($Sym.DecoR)" -Center
    Write-BoxLine
    Write-BoxEdge $Sym.BL $Sym.BR
}
Set-Alias kawaii Show-Kawaii

if ($Host.Name -eq 'ConsoleHost') { Show-Kawaii }
'@

$profileDir = Split-Path $PROFILE
if (-not (Test-Path $profileDir)) { New-Item -ItemType Directory -Path $profileDir | Out-Null }
if (Test-Path $PROFILE) { Copy-Item $PROFILE "$PROFILE.bak" -Force }   # keep a backup of the old profile
Set-Content -Path $PROFILE -Value ($profileHeader + $profileBody) -Encoding UTF8

Write-Host ''
Write-Host "Theme '$ThemeName' installed! Open a new window with:  start powershell" -ForegroundColor Magenta
