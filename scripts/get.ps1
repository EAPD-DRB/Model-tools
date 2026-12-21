# Get the OG model skills on Windows with one line, in PowerShell:
#
#   irm https://raw.githubusercontent.com/EAPD-DRB/Model-tools/main/scripts/get.ps1 | iex
#
# It makes sure git is there (if not, it downloads Git for Windows' official portable edition,
# MinGit, into your own folder: no administrator rights, checksum-verified), puts Model-tools in
# your home folder (or updates it), copies the OG skills to where Codex and Claude Code read
# them, and makes a work folder (it asks where; Enter means ~\og-work) where the assistant
# installs and runs the country models. Pasting it again updates the skills.
#
# Everything is inside a function and ends with `return`, never `exit`: this text runs in your
# own PowerShell window, and `exit` would close it.

function Get-OgSkills {
    # Messages programs such as git write to stderr are not errors here: results are judged by
    # exit codes. A window (or a profile) set to stop on any error would otherwise end the getter
    # at git's first progress line; this setting only lasts inside this function.
    $ErrorActionPreference = "Continue"

    $Repo   = if ($env:MODEL_TOOLS_REPO)   { $env:MODEL_TOOLS_REPO }   else { "https://github.com/EAPD-DRB/Model-tools.git" }
    $Branch = if ($env:MODEL_TOOLS_BRANCH) { $env:MODEL_TOOLS_BRANCH } else { "main" }
    $Target = Join-Path $HOME "Model-tools"
    $Shown  = "~\Model-tools"
    $Skills = @("og-run", "og-country-calibration", "og-multi-industry-calibration", "og-scenario-report", "og-solver-diagnosis")
    $Mark   = "<!-- Written by Model-tools' getter, which refreshes this file while this line is here. -->"

    # Windows PowerShell 5.1 can default to old TLS; GitHub needs 1.2. Progress bars make
    # downloads in 5.1 many times slower.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = "SilentlyContinue"

    function Fail($what, $hint) {
        Write-Host "FAILED" -ForegroundColor Red
        Write-Host ""
        Write-Host "  What went wrong: $what"
        if ($hint) { Write-Host "  $hint" }
    }

    Write-Host ""
    Write-Host "  Getting the OG model skills"
    Write-Host ""

    # -- 1. git ----------------------------------------------------------------------------
    $earlier = Join-Path $env:LOCALAPPDATA "Programs\MinGit\cmd"
    if (-not (Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $earlier "git.exe"))) {
        $env:Path = "$earlier;$env:Path"         # unpacked by an earlier run; this window had not seen it yet
    }
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-Host "  git ................................................. found"
    } else {
        Write-Host -NoNewline "  git ................................................. "
        try {
            $arch = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "arm64" } else { "64-bit" }
            try {
                $release = Invoke-RestMethod "https://api.github.com/repos/git-for-windows/git/releases/latest" -Headers @{ "User-Agent" = "Model-tools-getter" }
            } catch {
                $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
                if ($code -eq 403 -or $code -eq 429) { throw "GitHub is busy (too many downloads from this network in the last hour); try again in an hour" }
                throw "could not reach GitHub to find git ($($_.Exception.Message)); check the internet connection"
            }
            $asset = $release.assets | Where-Object { $_.name -match "^MinGit-[\d.]+-$arch\.zip$" } | Select-Object -First 1
            if (-not $asset) { $asset = $release.assets | Where-Object { $_.name -match "^MinGit-[\d.]+-64-bit\.zip$" } | Select-Object -First 1 }
            if (-not $asset) { throw "no MinGit download for $arch in Git for Windows' latest release" }
            $want = $null
            if ($asset.digest -and $asset.digest.StartsWith("sha256:")) { $want = $asset.digest.Substring(7) }
            if (-not $want) {
                $row = ($release.body -split "`n") | Where-Object { $_ -match [regex]::Escape($asset.name) + "\s*\|\s*([0-9a-fA-F]{64})" } | Select-Object -First 1
                if ($row -and ($row -match "([0-9a-fA-F]{64})")) { $want = $Matches[1] }
            }
            if (-not $want) { throw "Git for Windows did not publish a checksum for $($asset.name)" }
            $zip = Join-Path $env:TEMP $asset.name
            Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
            $got = (Get-FileHash $zip -Algorithm SHA256).Hash
            if ($got -ne $want.ToUpper()) { Remove-Item $zip -ErrorAction SilentlyContinue; throw "the git download is damaged (checksum mismatch); run this again" }
            $gitDir = Join-Path $env:LOCALAPPDATA "Programs\MinGit"
            if (Test-Path $gitDir) { Remove-Item $gitDir -Recurse -Force }
            Expand-Archive $zip -DestinationPath $gitDir -Force
            Remove-Item $zip -ErrorAction SilentlyContinue
            $gitCmd = Join-Path $gitDir "cmd"
            $env:Path = "$gitCmd;$env:Path"
            # For new terminals too: the user's own PATH, keeping its registry type so entries
            # such as %USERPROFILE%\... keep expanding.
            $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
            $old = $key.GetValue("Path", "", "DoNotExpandEnvironmentNames")
            $kind = if ($old) { $key.GetValueKind("Path") } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }
            if (-not (($old -split ";") -contains $gitCmd)) {
                $new = (($old.TrimEnd(";"), $gitCmd) | Where-Object { $_ }) -join ";"
                $key.SetValue("Path", $new, $kind)
            }
            $key.Close()
            # Setting (then removing) a user variable through .NET announces the change to
            # Windows, so windows opened from now on see the new PATH without signing out.
            [Environment]::SetEnvironmentVariable("MODEL_TOOLS_REFRESH", "1", "User")
            [Environment]::SetEnvironmentVariable("MODEL_TOOLS_REFRESH", $null, "User")
            if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git was unpacked to $gitDir but does not run" }
            Write-Host "installed (Git for Windows $($release.tag_name), for you only)"
        } catch {
            Fail $_.Exception.Message "You can install git yourself (https://git-scm.com/download/win), then paste the same line again."
            return
        }
    }

    # -- 2. Model-tools --------------------------------------------------------------------
    Write-Host -NoNewline "  Model-tools ......................................... "
    if (Test-Path (Join-Path $Target ".git")) {
        git -C $Target pull --ff-only --quiet 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "up to date ($Shown)"
        } else {
            $changes = git -C $Target status --porcelain --untracked-files=no 2>$null
            $why = if ($changes) { "has changes of its own" } else { "could not be updated (no internet, or it was switched to another version)" }
            Write-Host "kept as it is" -ForegroundColor Yellow
            Write-Host "       note: $Shown $why; the skills are copied from it as it is."
        }
    } elseif (Test-Path $Target) {
        Fail "$Target already exists and is not a copy of Model-tools." "Move or rename it, then paste the same line again."
        return
    } else {
        git clone --quiet --branch $Branch $Repo $Target 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Fail "could not download Model-tools from $Repo." "Check the internet connection, then paste the same line again."
            return
        }
        Write-Host "downloaded ($Shown)"
    }

    # -- 3. the skills, for Codex and for Claude Code --------------------------------------
    # Real copies in each assistant's own folder (Codex reads ~\.agents\skills, Claude Code
    # ~\.claude\skills). An older copy is moved aside to <folder>-old\<date>\, never deleted.
    Write-Host -NoNewline "  OG skills for Codex and Claude Code ................. "
    function Get-TreeHash($dir) {
        $files = Get-ChildItem $dir -Recurse -File | Sort-Object FullName
        ($files | ForEach-Object { $_.FullName.Substring($dir.Length) + ":" + (Get-FileHash $_.FullName -Algorithm SHA256).Hash }) -join "|"
    }
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $copied = 0
    try {
        foreach ($dir in @((Join-Path $HOME ".agents\skills"), (Join-Path $HOME ".claude\skills"))) {
            New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop | Out-Null
            foreach ($skill in $Skills) {
                $src = Join-Path $Target "skills\$skill"
                if (-not (Test-Path $src)) { throw "$Shown has no skill named $skill; paste the same line again" }
                $dst = Join-Path $dir $skill
                if (Test-Path $dst) {
                    if ((Get-TreeHash $src) -eq (Get-TreeHash $dst)) { continue }      # already this version
                    $aside = Join-Path "$dir-old" $stamp
                    New-Item -ItemType Directory -Force -Path $aside -ErrorAction Stop | Out-Null
                    Move-Item $dst $aside -ErrorAction Stop
                }
                Copy-Item $src $dst -Recurse -ErrorAction Stop
                $copied++
            }
        }
    } catch {
        Fail $_.Exception.Message "Close anything using the skills folders, then paste the same line again."
        return
    }
    if ($copied -eq 0) { Write-Host "up to date" } else { Write-Host "installed" }

    # -- 4. the work folder ----------------------------------------------------------------
    # Asked, with ~\og-work (or the folder chosen last time) as the Enter default. With no one to
    # answer (a scripted run) the default is used. $env:OG_WORK, when set, answers it.
    $remember = Join-Path $Target ".og-work-location"
    $default = Join-Path $HOME "og-work"
    if (Test-Path $remember) { $saved = (Get-Content $remember -TotalCount 1); if ($saved) { $default = $saved.Trim() } }
    $Work = $env:OG_WORK
    if (-not $Work -and -not [Console]::IsInputRedirected) {
        $shownDefault = if ($default.StartsWith($HOME)) { "~" + $default.Substring($HOME.Length) } else { $default }
        Write-Host ""
        Write-Host "  >>> YOUR TURN <<<"
        Write-Host "  The country models and your scenarios go in one work folder (about 1 GB per model)."
        Write-Host "  Press Enter for the suggested folder, or type another."
        $Work = Read-Host "  Work folder? [$shownDefault]"
        Write-Host ""
    }
    if (-not $Work) { $Work = $default }
    $Work = $Work.Trim().Trim('"')
    if ($Work -eq "~") { $Work = $HOME }
    elseif ($Work.StartsWith("~\") -or $Work.StartsWith("~/")) { $Work = Join-Path $HOME $Work.Substring(2) }
    elseif (-not [IO.Path]::IsPathRooted($Work)) { $Work = Join-Path $HOME $Work }   # a bare name: a folder in your home folder
    $shownWork = if ($Work.StartsWith($HOME)) { "~" + $Work.Substring($HOME.Length) } else { $Work }
    Write-Host -NoNewline "  Work folder ......................................... "
    if ((Test-Path $Work) -and -not (Test-Path $Work -PathType Container)) {
        Fail "$shownWork exists and is a file, not a folder." "Paste the same line again and choose another folder."
        return
    }
    try {
        New-Item -ItemType Directory -Force -Path $Work -ErrorAction Stop | Out-Null
    } catch {
        Fail "could not create $shownWork." "Check that you can write there, then paste the same line again and choose another folder."
        return
    }
    try { [IO.File]::WriteAllText($remember, $Work) } catch {}
    $agents = @"
$Mark
# OG model work folder

OG-Core country models (OG-PHL, OG-ETH and the others) are installed and run here with an AI
assistant and the OG skills: og-run, og-country-calibration, og-multi-industry-calibration,
og-scenario-report and og-solver-diagnosis.

- **Install** country models here with OG-Core's installer, as og-run describes: run it from
  this folder, so each model is cloned into its own folder (``OG-PHL/``, ``OG-ETH/``). Say what will
  be installed and how long it takes first.
- **The model folders are the models:** the user does not edit them, so updating or reinstalling a
  model never touches anyone's work. The model's own example writes its results inside it.
- **Scenarios** go in ``runs/<OG-XXX>/<scenario>/``: the scenario script, made from the country's
  example as og-run describes, with its results and ``run_info.json`` beside it. Running it again
  replaces that folder's results.
- **Before every run,** og-run's check; ``--strict`` only when testing code or reporting a bug.
  Say what will run and how long it should take, and run one solve at a time.
- **Run the models outside the sandbox,** if your commands run in one (Codex's do): they use several
  processes that talk to each other over local connections. Ask for permission when you start a run.
- **Results** are presented with og-scenario-report, in plain terms.
"@
    $kept = @()
    foreach ($pair in @(@("AGENTS.md", $agents), @("CLAUDE.md", "$Mark`n@AGENTS.md`n"))) {
        $file = Join-Path $Work $pair[0]
        if ((Test-Path $file) -and ((Get-Content $file -TotalCount 1) -ne $Mark)) { $kept += $pair[0]; continue }
        # UTF-8 without a byte-order mark, which both assistants read cleanly
        [IO.File]::WriteAllText($file, ($pair[1] -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
    }
    Write-Host "ready ($shownWork)"
    if ($kept) { Write-Host "       note: $($kept -join ', ') already existed with your own text, so it was left as it is." }

    # -- done: this text runs in your own window, so it can move it to the work folder ------
    Set-Location $Work
    Write-Host ""
    Write-Host "  Ready. Open the Codex app, open this folder and start a chat there:"
    Write-Host ""
    Write-Host "      $Work"
    Write-Host ""
    Write-Host '  Then ask in plain words, for example: "Install OG-PHL and run its baseline."'
    Write-Host '  (In a terminal instead: this window is already in that folder; type codex or claude.)'
    Write-Host ""
}

Get-OgSkills
