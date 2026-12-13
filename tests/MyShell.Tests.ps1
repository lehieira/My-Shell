$RepoRoot = Split-Path -Parent $PSScriptRoot
$InstallScript = Join-Path $RepoRoot "install.ps1"
$InstallSh = Join-Path $RepoRoot "install.sh"

Describe "My-Shell Cross-Platform Terminal Installer" {
    Context "AC-01: Repository Structure, Templates & Repo URLs" {
        It "contains all terminal templates and points install.ps1 / install.sh to lehieira/My-Shell" {
            (Join-Path $RepoRoot "terminal\oh-my-posh\custom.omp.json") | Should Exist
            (Join-Path $RepoRoot "terminal\powershell\Microsoft.PowerShell_profile.ps1") | Should Exist
            (Join-Path $RepoRoot "terminal\windows-powershell\Microsoft.PowerShell_profile.ps1") | Should Exist
            (Join-Path $RepoRoot "terminal\windows-terminal\settings.template.json") | Should Exist
            $InstallScript | Should Exist
            $InstallSh | Should Exist

            $psContent = [System.IO.File]::ReadAllText($InstallScript, [System.Text.Encoding]::UTF8)
            $shContent = [System.IO.File]::ReadAllText($InstallSh, [System.Text.Encoding]::UTF8)
            $psContent | Should Match "https://github\.com/lehieira/My-Shell/archive/refs/heads/main\.zip"
            $shContent | Should Match "https://github\.com/lehieira/My-Shell/archive/refs/heads/main\.tar\.gz"
            $psContent | Should Not Match "Install-AntigravityAssets|validate_skills\.ps1"
            $shContent | Should Not Match "install_antigravity_assets"
        }
    }

    Context "AC-02: Safe Merge, Legacy Block Migration, Backup & Idempotency" {
        It "preserves existing profiles/WT/VS Code settings, upgrades legacy Better-Skill block cleanly, and is idempotent" {
            $sandbox = Join-Path $TestDrive "myshell-sandbox"
            $fakeHome = Join-Path $sandbox "home"
            $fakeAppData = Join-Path $sandbox "appdata"
            $fakeLocalAppData = Join-Path $sandbox "localappdata"
            $fakeWtDir = Join-Path $fakeLocalAppData "Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState"
            $fakeWt = Join-Path $fakeWtDir "settings.json"
            $fakeVsCodeSettings = Join-Path $fakeAppData "Code\User\settings.json"

            New-Item -ItemType Directory -Force $fakeWtDir | Out-Null
            New-Item -ItemType Directory -Force (Join-Path $fakeAppData "Code\User") | Out-Null
            New-Item -ItemType Directory -Force (Join-Path $fakeHome "Documents\PowerShell") | Out-Null

            $existingWt = @'
{
  "defaultProfile": "{c6f74b21-f533-5be9-b155-2fbe36596bca}",
  "keybindings": [
    { "id": "User.CustomAction", "keys": "alt+f4" }
  ],
  "profiles": {
    "defaults": {},
    "list": [
      {
        "guid": "{c6f74b21-f533-5be9-b155-2fbe36596bca}",
        "name": "Ubuntu",
        "source": "Microsoft.WSL"
      }
    ]
  }
}
'@
            [System.IO.File]::WriteAllText($fakeWt, $existingWt, [System.Text.UTF8Encoding]::new($false))
            [System.IO.File]::WriteAllText($fakeVsCodeSettings, '{"editor.fontSize": 14}', [System.Text.UTF8Encoding]::new($false))

            # Seed profile with user alias + legacy Better-Skill marker block
            $pwshProfile = Join-Path $fakeHome "Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
            $seedProfile = @"
Set-Alias ll Get-ChildItem

# >>> Better-Skill Oh My Posh >>>
Write-Host "legacy"
# <<< Better-Skill Oh My Posh <<<
"@
            [System.IO.File]::WriteAllText($pwshProfile, $seedProfile, [System.Text.UTF8Encoding]::new($false))

            # Run 1 & Run 2 (idempotency)
            & $InstallScript -TargetHome $fakeHome -AppDataDir $fakeAppData -LocalAppDataDir $fakeLocalAppData -WtSettingsPath $fakeWt -SkipPackageInstall -SkipCommandProbe
            $LASTEXITCODE | Should Be 0
            & $InstallScript -TargetHome $fakeHome -AppDataDir $fakeAppData -LocalAppDataDir $fakeLocalAppData -WtSettingsPath $fakeWt -SkipPackageInstall -SkipCommandProbe
            $LASTEXITCODE | Should Be 0

            # Verify OMP theme & profile migration + idempotency
            (Join-Path $fakeHome ".config\oh-my-posh\custom.omp.json") | Should Exist
            $profText = [System.IO.File]::ReadAllText($pwshProfile)
            $profText | Should Match "Set-Alias ll Get-ChildItem"
            $profText | Should Not Match ">>> Better-Skill Oh My Posh >>>"
            ([regex]::Matches($profText, ">>> My-Shell Oh My Posh >>>")).Count | Should Be 1

            # Verify WT safe merge + backup + no hardcoded username
            @(Get-ChildItem $fakeWtDir -Filter "settings.json.bak.*").Count | Should BeGreaterThan 0
            $mergedWt = Get-Content $fakeWt -Raw | ConvertFrom-Json
            $mergedWt.defaultProfile | Should Be "{574e775e-4f2a-5b96-ac1e-a2962a402336}"
            $mergedWt.profiles.defaults.font.face | Should Be "FiraCode Nerd Font"
            @($mergedWt.profiles.list | Where-Object { $_.name -eq "Ubuntu" }).Count | Should Be 1
            $pwshProf = $mergedWt.profiles.list | Where-Object { $_.guid -eq "{574e775e-4f2a-5b96-ac1e-a2962a402336}" }
            $pwshProf.name | Should Be "/~"
            $pwshProf.font.face | Should Be "FiraCode Nerd Font Mono"
            $pwshProf.font.size | Should Be 10
            $pwshProf.font.weight | Should Be "semi-bold"
            @($mergedWt.keybindings | Where-Object { $_.keys -eq "alt+f4" }).Count | Should Be 1
            @($mergedWt.keybindings | Where-Object { $_.keys -eq "ctrl+v" }).Count | Should Be 1

            # Verify VS Code settings merge preserved existing settings + backup
            @(Get-ChildItem (Join-Path $fakeAppData "Code\User") -Filter "settings.json.bak.*").Count | Should BeGreaterThan 0
            $mergedVs = Get-Content $fakeVsCodeSettings -Raw | ConvertFrom-Json
            $mergedVs.'editor.fontSize' | Should Be 14
            $mergedVs.'terminal.integrated.fontFamily' | Should Be "FiraCode Nerd Font"
        }

        It "respects -SkipIdeSettings and -DryRun cleanly" {
            $sandbox = Join-Path $TestDrive "myshell-skip-ide"
            $fakeHome = Join-Path $sandbox "home"
            $fakeAppData = Join-Path $sandbox "appdata"
            $fakeLocalAppData = Join-Path $sandbox "localappdata"
            $fakeVs = Join-Path $fakeAppData "Code\User\settings.json"
            New-Item -ItemType Directory -Force (Join-Path $fakeAppData "Code\User") | Out-Null
            New-Item -ItemType Directory -Force $fakeHome | Out-Null
            New-Item -ItemType Directory -Force $fakeLocalAppData | Out-Null
            [System.IO.File]::WriteAllText($fakeVs, '{"editor.tabSize": 2}', [System.Text.UTF8Encoding]::new($false))

            & $InstallScript -TargetHome $fakeHome -AppDataDir $fakeAppData -LocalAppDataDir $fakeLocalAppData -SkipPackageInstall -SkipIdeSettings -SkipCommandProbe
            $LASTEXITCODE | Should Be 0
            ([System.IO.File]::ReadAllText($fakeVs)) | Should Be '{"editor.tabSize": 2}'

            $dryOut = (& $InstallScript -DryRun *>&1 | Out-String)
            $LASTEXITCODE | Should Be 0
            $dryOut | Should Match "PowerShell 7\.7\.0"
            $dryOut | Should Match "Windows Terminal 1\.25\.3131\.0"
        }
    }

    Context "AC-03: Persistent Windows Font Installation (TTF Name ID 4 & Registry Self-Healing)" {
        function New-SyntheticTtfFile {
            param([string]$Path, [string]$FullFontName)
            $ms = New-Object System.IO.MemoryStream
            $bw = New-Object System.IO.BinaryWriter($ms)
            function Write-U16BE([System.IO.BinaryWriter]$w, [uint16]$v) {
                $w.Write([byte](($v -shr 8) -band 0xFF))
                $w.Write([byte]($v -band 0xFF))
            }
            function Write-U32BE([System.IO.BinaryWriter]$w, [uint32]$v) {
                $w.Write([byte](($v -shr 24) -band 0xFF))
                $w.Write([byte](($v -shr 16) -band 0xFF))
                $w.Write([byte](($v -shr 8) -band 0xFF))
                $w.Write([byte]($v -band 0xFF))
            }
            $strBytes = [System.Text.Encoding]::BigEndianUnicode.GetBytes($FullFontName)
            $nameTableOffset = [uint32]28
            $nameTableLength = [uint32](6 + 12 + $strBytes.Length)
            Write-U32BE $bw 0x00010000; Write-U16BE $bw 1; Write-U16BE $bw 16; Write-U16BE $bw 0; Write-U16BE $bw 0
            $bw.Write([System.Text.Encoding]::ASCII.GetBytes("name"))
            Write-U32BE $bw 0; Write-U32BE $bw $nameTableOffset; Write-U32BE $bw $nameTableLength
            Write-U16BE $bw 0; Write-U16BE $bw 1; Write-U16BE $bw 18
            Write-U16BE $bw 3; Write-U16BE $bw 1; Write-U16BE $bw 0x0409; Write-U16BE $bw 4; Write-U16BE $bw ([uint16]$strBytes.Length); Write-U16BE $bw 0
            $bw.Write($strBytes); $bw.Flush()
            [System.IO.File]::WriteAllBytes($Path, $ms.ToArray())
            $bw.Dispose(); $ms.Dispose()
        }

        It "parses TrueType Full Font Name and repairs HKCU/HKLM registry keys cleanly" {
            . $InstallScript -LoadFunctionsOnly

            $consola = Join-Path $env:SystemRoot "Fonts\consola.ttf"
            if (Test-Path $consola) {
                (Get-TrueTypeFontFullName -FontPath $consola) | Should Match "Consolas"
            }

            $srcDir = Join-Path $TestDrive "font-src"
            $userFontDir = Join-Path $TestDrive "font-user"
            $sysFontDir = Join-Path $TestDrive "font-sys"
            New-Item -ItemType Directory -Force $srcDir, $userFontDir, $sysFontDir | Out-Null

            $fixtures = @(
                @{ File = "FiraCodeNerdFont-Regular.ttf";      Name = "FiraCode Nerd Font Regular" },
                @{ File = "FiraCodeNerdFontMono-Regular.ttf";  Name = "FiraCode Nerd Font Mono Regular" },
                @{ File = "FiraCodeNerdFontMono-SemiBold.ttf"; Name = "FiraCode Nerd Font Mono SemiBold" }
            )
            foreach ($fx in $fixtures) {
                New-SyntheticTtfFile -Path (Join-Path $srcDir $fx.File) -FullFontName $fx.Name
            }
            $srcFiles = Get-ChildItem -LiteralPath $srcDir -Filter "*.ttf"

            $guid = [guid]::NewGuid().ToString("N")
            $testRegUser = "HKCU:\Software\MyShellTest-$guid-User"
            $testRegSys  = "HKCU:\Software\MyShellTest-$guid-Sys"
            try {
                New-Item -Path $testRegUser, $testRegSys -Force | Out-Null
                Copy-Item -Force (Join-Path $srcDir "*.ttf") $userFontDir
                New-ItemProperty -Path $testRegUser -Name "FiraCodeNerdFontMono-SemiBold (TrueType)" -Value (Join-Path $userFontDir "FiraCodeNerdFontMono-SemiBold.ttf") -PropertyType String -Force | Out-Null

                (Test-FiraCodeFontRegistered -FontDir $userFontDir -RegistryPath $testRegUser -ExpectFullPath) | Should Be $false
                Register-FontFiles -SourceFiles $srcFiles -FontDir $userFontDir -RegistryPath $testRegUser -StoreFullPath -SkipWin32Broadcast | Out-Null

                $propsUser = Get-ItemProperty -Path $testRegUser
                ($null -eq $propsUser.PSObject.Properties["FiraCodeNerdFontMono-SemiBold (TrueType)"]) | Should Be $true
                $propsUser."FiraCode Nerd Font Regular (TrueType)" | Should Be (Join-Path $userFontDir "FiraCodeNerdFont-Regular.ttf")
                (Test-FiraCodeFontRegistered -FontDir $userFontDir -RegistryPath $testRegUser -ExpectFullPath) | Should Be $true

                Register-FontFiles -SourceFiles $srcFiles -FontDir $sysFontDir -RegistryPath $testRegSys -SkipWin32Broadcast | Out-Null
                (Test-FiraCodeFontRegistered -FontDir $sysFontDir -RegistryPath $testRegSys) | Should Be $true
            } finally {
                if (Test-Path $testRegUser) { Remove-Item -Path $testRegUser -Recurse -Force -ErrorAction SilentlyContinue }
                if (Test-Path $testRegSys)  { Remove-Item -Path $testRegSys  -Recurse -Force -ErrorAction SilentlyContinue }
            }
        }
    }

    Context "AC-04: ExecutionPolicy = Restricted & Zip-Slip Protection" {
        It "executes install.ps1 under -ExecutionPolicy Restricted and blocks Zip-Slip" {
            $sandbox = Join-Path $TestDrive "restricted-myshell"
            $fakeHome = Join-Path $sandbox "home"
            $fakeAppData = Join-Path $sandbox "appdata"
            $fakeLocalAppData = Join-Path $sandbox "localappdata"
            $fakeWt = Join-Path $fakeLocalAppData "Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
            New-Item -ItemType Directory -Force $fakeHome, $fakeAppData, $fakeLocalAppData | Out-Null

            $winPs = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
            $prevSrc = $env:MY_SHELL_SOURCE_DIR
            $prevInst = $env:MS_TEST_INSTALLER
            $prevHome = $env:MS_TEST_HOME
            $prevApp = $env:MS_TEST_APPDATA
            $prevLocal = $env:MS_TEST_LOCALAPPDATA
            $prevWt = $env:MS_TEST_WT
            try {
                $env:MY_SHELL_SOURCE_DIR = $RepoRoot
                $env:MS_TEST_INSTALLER = $InstallScript
                $env:MS_TEST_HOME = $fakeHome
                $env:MS_TEST_APPDATA = $fakeAppData
                $env:MS_TEST_LOCALAPPDATA = $fakeLocalAppData
                $env:MS_TEST_WT = $fakeWt

                $runner = @'
$ErrorActionPreference = 'Stop'
$code = [System.IO.File]::ReadAllText($env:MS_TEST_INSTALLER, [System.Text.Encoding]::UTF8)
$sb = [scriptblock]::Create($code)
& $sb -TargetHome $env:MS_TEST_HOME -AppDataDir $env:MS_TEST_APPDATA -LocalAppDataDir $env:MS_TEST_LOCALAPPDATA -WtSettingsPath $env:MS_TEST_WT -SkipPackageInstall -SkipCommandProbe
'@
                $encoded = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($runner))
                $out = (& $winPs -NoProfile -NonInteractive -ExecutionPolicy Restricted -EncodedCommand $encoded *>&1 | Out-String)
                $exitCode = $LASTEXITCODE
            } finally {
                $env:MY_SHELL_SOURCE_DIR = $prevSrc
                $env:MS_TEST_INSTALLER = $prevInst
                $env:MS_TEST_HOME = $prevHome
                $env:MS_TEST_APPDATA = $prevApp
                $env:MS_TEST_LOCALAPPDATA = $prevLocal
                $env:MS_TEST_WT = $prevWt
            }

            if ($exitCode -ne 0) { throw "Restricted execution failed ($exitCode): $out" }
            $out | Should Not Match "running scripts is disabled|PSSecurityException"
            $out | Should Match "Done!"

            # Zip-Slip guard
            . $InstallScript -LoadFunctionsOnly
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $evilZip = Join-Path $sandbox "evil.zip"
            $fs = [System.IO.File]::Open($evilZip, [System.IO.FileMode]::Create)
            $za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
            $entry = $za.CreateEntry("../escape.txt")
            $sw = New-Object System.IO.StreamWriter($entry.Open()); $sw.Write("x"); $sw.Dispose()
            $za.Dispose(); $fs.Dispose()

            $blocked = $false
            try { Expand-ZipArchiveNative -ZipPath $evilZip -DestinationDir (Join-Path $sandbox "evil-dst") }
            catch { if ($_.Exception.Message -match "Blocked unsafe archive entry") { $blocked = $true } }
            $blocked | Should Be $true
        }
    }

    Context "AC-06: Secret & PII Hygiene Scan" {
        It "contains no forbidden secret/data files or personal paths/tokens" {
            $forbiddenFiles = @(Get-ChildItem $RepoRoot -Recurse -File | Where-Object {
                $_.FullName -notmatch '\\\.git\\' -and
                $_.Extension -in @('.env', '.db', '.sqlite', '.log', '.pem', '.key', '.csv', '.sql')
            })
            $forbiddenFiles.Count | Should Be 0

            $textFiles = Get-ChildItem $RepoRoot -Recurse -File | Where-Object {
                $_.FullName -notmatch '\\\.git\\' -and
                $_.FullName -notmatch '\\tests\\' -and
                $_.FullName -notmatch '\\\.specify\\' -and
                $_.FullName -notmatch '\\\.antigravity\\'
            }
            $hits = $textFiles | Select-String -Pattern 'C:\\Users\\lehie|C:\\Users\\Hieira|C:\\Users\\ad|0mxlinh|haimtts|(?m)^-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk_live_[A-Za-z0-9]{16,}|AIzaSy[A-Za-z0-9_-]{20,}' -AllMatches
            if ($hits) {
                $msg = ($hits | ForEach-Object { "$($_.Path):$($_.LineNumber)" }) -join "; "
                throw "Found forbidden pattern in: $msg"
            }
        }
    }
}
