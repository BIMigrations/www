# BIMControl installer for Windows (PowerShell 5.1 or newer).
#
#   irm https://bimigrations.com/downloads/bimcontrol/install.ps1 | iex
#
# Finds Python 3.11 or newer (or installs one for you, with no administrator rights), installs
# BIMControl into a private environment, and starts it. Run it again any time: it updates to the
# latest version. Everything is kept in %USERPROFILE%\.bimcontrol except the Start menu shortcut, the app's log
# (%LOCALAPPDATA%\BIMControl) and the key BIMDash gives it when paired (the Windows credential store).
# One more entry outside it, only when you say yes to the question it asks (or BIMCONTROL_ADD_TO_PATH=yes): the folder of the `bimcontrol` command is
# added to YOUR PATH (the list of folders Windows looks in for a command; no administrator rights, nobody else's PATH).
#
# Run as a file it can also install without the website:
#   powershell -ExecutionPolicy Bypass -File install.ps1  
#       from the folder a zip unpacks to (beside latest.txt and its wheel): installs that wheel
#       and fetches nothing from bimigrations.com
#   powershell -ExecutionPolicy Bypass -File packaging\install.ps1
#       from a checkout of the repository: installs that checkout
# Under `irm | iex` there is no file, so customers never take either path.
#
# Settings (environment variables, all optional, mostly for testing and support):
#   BIMCONTROL_SOURCE         install from this checkout (found on its own when run from one)
#   BIMCONTROL_BASE           where latest.txt and the wheel are downloaded from
#   BIMCONTROL_HOME           install folder (default %USERPROFILE%\.bimcontrol; the same folder holds the app's data)
#   BIMCONTROL_CHECK=1        install, run the self-test (ui --check), do not open the app
#   BIMCONTROL_FORCE_UV=1     ignore any Python already on the machine (an environment from an earlier run that still works is kept as it is)
#   BIMCONTROL_UV_INSTALLER   where the Python installer (uv) is fetched from if one is needed
#   BIMCONTROL_NO_LAUNCH=1    install only
#   BIMCONTROL_NO_APP=1       skip the Start menu shortcut
#   BIMCONTROL_ADD_TO_PATH    yes: add the command's folder to your PATH without asking; no: never (and do not ask). Not set: asked in the console, when there is one (a no is kept; no answer is asked again next run);
#                             with none, the line to run is printed
#
# This file is plain ASCII on purpose: `irm` decodes what it downloads, and a stray character
# in the wrong encoding would break the script. It also runs under PowerShell 7 on a Mac or Linux
# box (the paths that differ are the $onWindows lines), which is how its logic is tested.

# What the user's PATH becomes with `dir` in it, or $null when it is there already (an entry is the same when it names the same folder: case and a closing slash do not
# matter, and %VAR% in an entry is read as it expands). Never reorders or drops what is there. A top-level function so a test can load it alone.
function Add-ToPathValue([string]$Current, [string]$Dir, [string]$Sep = ';') {
    $want = $Dir.TrimEnd('\', '/')
    foreach ($entry in $Current.Split($Sep)) {
        $e = [Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"')).TrimEnd('\', '/')
        if ($e -and ($e -ieq $want)) { return $null }
    }
    if (-not $Current.Trim()) { return $Dir }
    return $Current.TrimEnd($Sep) + $Sep + $Dir
}

# A function, so `exit` never closes the user's terminal, nothing but this function, `Add-ToPathValue` and `$global:LASTEXITCODE` stays in their session (they stay until the window is closed), and two process-wide settings of the web client that the downloads need (TLS 1.2 and the credentials of the proxy, set below and not put back),
# and a truncated download runs nothing at all.
function Install-BIMControl {
    param([string]$ScriptDir = '')

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # progress bars make Invoke-WebRequest very slow on 5.1
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
    try { [Net.WebRequest]::DefaultWebProxy.Credentials = [Net.CredentialCache]::DefaultCredentials } catch { }   # 5.1 sends no proxy credentials of its own: a company proxy answers 407

    $onWindows = ($env:OS -eq 'Windows_NT')
    $userHome = if ($env:USERPROFILE) { $env:USERPROFILE } else { $env:HOME }
    $base = if ($env:BIMCONTROL_BASE) { $env:BIMCONTROL_BASE.TrimEnd('/') } else { 'https://bimigrations.com/downloads/bimcontrol' }
    $homeDir = if ($env:BIMCONTROL_HOME) { $env:BIMCONTROL_HOME } else { Join-Path $userHome '.bimcontrol' }
    $uvInstaller = if ($env:BIMCONTROL_UV_INSTALLER) { $env:BIMCONTROL_UV_INSTALLER } else { 'https://astral.sh/uv/install.ps1' }
    $extras = 'ui,powerbi,domo,warehouse,export'   # what packaging/start.py installs too
    $venv = Join-Path $homeDir 'venv'
    $venvBin = Join-Path $venv $(if ($onWindows) { 'Scripts' } else { 'bin' })
    $venvPy = Join-Path $venvBin $(if ($onWindows) { 'python.exe' } else { 'python' })
    $venvPyw = Join-Path $venvBin $(if ($onWindows) { 'pythonw.exe' } else { 'python' })   # no console window
    $uvName = if ($onWindows) { 'uv.exe' } else { 'uv' }
    $shellExe = if ($onWindows) { 'powershell.exe' } else { 'pwsh' }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('bimcontrol-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $homeDir, $tmp | Out-Null
    $log = Join-Path $homeDir 'install.log'   # everything the steps print, kept for support; the last run only
    [IO.File]::WriteAllText($log, "The log of the last run of the installer. It may hold folder names, addresses and your Windows user name (your PATH is written here before it is changed, so that it can be put back): read it before you send it to anyone.`n")

    $state = @{ Tail = $false }
    # What the installer sets for uv is for its own steps: under `irm | iex` this is the customer's own session, which keeps nothing of it afterwards.
    $savedEnv = @{}
    foreach ($name in 'UV_UNMANAGED_INSTALL', 'UV_PYTHON_INSTALL_DIR', 'UV_PYTHON_INSTALL_REGISTRY') { $savedEnv[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }

    function Say([string]$Text = '') { Write-Host $Text }
    function Step([string]$Title) { Write-Host ''; Write-Host ('== ' + $Title) }
    # A path as PowerShell takes it when pasted: bare when it is plain, else `& 'path'` (the call operator, with every quote doubled: PowerShell also reads U+2018, U+2019, U+201A and U+201B as a single quote, so `O'Brien` written with a curly one ends the string; the \u escapes keep this file ASCII).
    function Show-Command([string]$Path) { if ($Path -match '^[A-Za-z0-9_.:\\/\-]+$') { $Path } else { "& '" + [regex]::Replace($Path, '[\u0027\u2018\u2019\u201A\u201B]', '$0$0') + "'" } }
    function Add-Log([string]$Text) { [IO.File]::AppendAllText($log, $Text + "`n") }
    # Fail "what went wrong" [$true]: stops the install; $true also shows the failed step's last output.
    function Fail([string]$Message, [bool]$WithTail = $false) { $state.Tail = $WithTail; throw $Message }
    function Quote-Arg([string]$Arg) { if ($Arg -match '[\s"]') { '"' + ($Arg -replace '"', '\"') + '"' } else { $Arg } }

    # Invoke-Step "what is happening" file arg...  Quiet: its output goes to the log.
    # Returns $true when the command exits 0.
    function Invoke-Step([string]$Message, [string]$File, [string[]]$ArgList = @()) {
        Say ('   ... ' + $Message)
        Add-Log ("`n>>> " + $Message)
        $outFile = Join-Path $tmp ([Guid]::NewGuid().ToString('N') + '.out')
        $errFile = $outFile + '.err'
        $params = @{ FilePath = $File; NoNewWindow = $true; PassThru = $true; RedirectStandardOutput = $outFile; RedirectStandardError = $errFile }
        if ($ArgList.Count -gt 0) { $params.ArgumentList = (($ArgList | ForEach-Object { Quote-Arg $_ }) -join ' ') }
        try { $proc = Start-Process @params }
        catch { Add-Log $_.Exception.Message; return $false }   # the program is not there, or would not start
        $null = $proc.Handle   # keeps the exit code readable once the process has ended
        $proc.WaitForExit()
        foreach ($f in $outFile, $errFile) { if (Test-Path -LiteralPath $f) { [IO.File]::AppendAllText($log, [IO.File]::ReadAllText($f)) } }
        return ($proc.ExitCode -eq 0)
    }

    function Get-Field([string]$Text, [string]$Name) {
        $line = ($Text -split "`n") | Where-Object { $_ -match ('^' + $Name + '=') } | Select-Object -First 1
        if ($line) { return ($line -replace ('^' + $Name + '='), '').Trim() } else { return '' }
    }

    try {
        Say ''
        Say 'BIMControl  (BI Migrations)'
        Say 'Migrates dashboards, data and logic to Power BI / Fabric, and checks the numbers match.'

        # --- where the app comes from -------------------------------------------------
        # A checkout (found around this file, or BIMCONTROL_SOURCE), or a folder with latest.txt and
        # its wheel beside this file (the zip), or the website. $ScriptDir is empty under `irm | iex`.
        $src = $env:BIMCONTROL_SOURCE
        $folder = ''
        if ($ScriptDir) {
            $repo = Split-Path -Parent $ScriptDir
            if (-not $src -and (Test-Path -LiteralPath (Join-Path $ScriptDir 'start.py')) -and $repo `
                -and (Test-Path -LiteralPath (Join-Path $repo 'pyproject.toml')) -and (Test-Path -LiteralPath (Join-Path $repo 'src\bimcontrol'))) {
                $src = $repo
            } elseif (-not $src -and (Test-Path -LiteralPath (Join-Path $ScriptDir 'latest.txt'))) {
                $named = Get-Field (Get-Content -LiteralPath (Join-Path $ScriptDir 'latest.txt') -Raw) 'wheel'
                if ($named -and (Test-Path -LiteralPath (Join-Path $ScriptDir $named))) { $folder = $ScriptDir }
            }
        }
        if ($src) {
            if (-not ((Test-Path -LiteralPath (Join-Path $src 'pyproject.toml')) -and (Test-Path -LiteralPath (Join-Path $src 'src\bimcontrol')))) { Fail "BIMCONTROL_SOURCE is not a checkout of BIMControl: $src" }
            $src = (Resolve-Path -LiteralPath $src).Path
        }

        $info = ''
        if ($src) {
            $pyproject = Get-Content -LiteralPath (Join-Path $src 'pyproject.toml') | Where-Object { $_ -match '^version\s*=\s*"' } | Select-Object -First 1
            $version = ($pyproject -replace '^version\s*=\s*"([^"]*)".*', '$1')
            Say "Installing from the checkout $src"
        } elseif ($folder) {
            $info = Get-Content -LiteralPath (Join-Path $folder 'latest.txt') -Raw
            Say "Installing from the folder $folder"
        } else {
            try { $info = (Invoke-WebRequest -UseBasicParsing "$base/latest.txt").Content }
            catch { Add-Log $_.Exception.Message; Fail "Could not reach $base/latest.txt. Check your internet connection (and your proxy, if your network has one)." $true }
            if ($info -is [byte[]]) { $info = [Text.Encoding]::UTF8.GetString($info) }
        }
        if (-not $src) {
            $version = Get-Field $info 'version'; $wheelName = Get-Field $info 'wheel'; $sha = Get-Field $info 'sha256'
            if (-not ($version -and $wheelName -and $sha)) { Fail 'The version information (latest.txt) is incomplete.' }
        }
        $shortVersion = ($version -split '\+')[0]
        Say "Version: $shortVersion"

        # --- a re-run over a running app ----------------------------------------------
        # pip cannot replace a library the running app has loaded ([WinError 5]) and the customer would only read "libraries failed"; when it could, a second copy of the app would start.
        # (A process whose path cannot be read is skipped: a system one, or a 64-bit one seen from a 32-bit PowerShell.)
        if (Test-Path -LiteralPath $venv) {
            $venvFull = (Resolve-Path -LiteralPath $venv).Path.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
            $running = @()
            foreach ($proc in @(Get-Process -ErrorAction SilentlyContinue)) {
                $procPath = $null
                try { $procPath = $proc.Path } catch { }
                if ($procPath -and $procPath.StartsWith($venvFull, [StringComparison]::OrdinalIgnoreCase)) { $running += $proc.ProcessName }
            }
            if ($running.Count -gt 0) { Fail ('BIMControl is running (' + (($running | Sort-Object -Unique) -join ', ') + '). Close it, then run this installer again.') }
        }

        # --- Python 3.11 or newer -----------------------------------------------------
        Step 'Python'
        # The processor the installer acts for: the machine's, not the shell's (an x64 PowerShell on an ARM64 PC reports AMD64 in the environment). BIMCONTROL_ARCH is for tests.
        # Any of the three sources saying ARM64 makes it one (an emulated x64 shell may report X64 in one and ARM64 in another).
        $arch = @($env:BIMCONTROL_ARCH -split ',')          # (BIMCONTROL_ARCH, for tests: one name or a comma list, as the three sources are)
        if (-not $arch[0] -and $onWindows) {
            $arch = @($env:PROCESSOR_ARCHITEW6432, $env:PROCESSOR_ARCHITECTURE)
            try { $arch += [string][Runtime.InteropServices.RuntimeInformation]::OSArchitecture } catch { }
        }
        $arm64 = ($arch -contains 'ARM64')
        # 64-bit only: Playwright (Domo) has no 32-bit Windows build, so a 32-bit Python would fail to install it.
        # No double quotes in code passed to `python -c`: Windows PowerShell 5.1 strips them from native arguments.
        # A native ARM64 Python on Windows is refused too: psycopg2-binary (the warehouse extra) has no win_arm64 wheel, so pip would try to build it and the install would end "libraries failed". The x64 Python runs on an ARM64 PC (emulated).
        # The build is read from sysconfig ('win-arm64' or 'win-amd64'), not from platform.machine(): that asks the machine, and what an emulated x64 Python answers on an ARM64 PC is not settled.
        $probe = 'import sys, sysconfig, venv, ensurepip; sys.exit(0 if sys.version_info >= (3, 11) and sys.maxsize > 2**32 and not (sys.platform == ''win32'' and ''arm64'' in sysconfig.get_platform().lower()) else 1)'
        function Test-Python([string[]]$Cmd) {
            try {
                $exe = $Cmd[0]; $rest = @($Cmd | Select-Object -Skip 1)
                & $exe @rest -c $probe 2>$null | Out-Null
                return ($LASTEXITCODE -eq 0)
            } catch { return $false }
        }
        function Test-Pip([string]$Exe) {
            try { & $Exe -m pip --version 2>$null | Out-Null; return ($LASTEXITCODE -eq 0) } catch { return $false }
        }
        $py = $null
        # An environment that works is all a re-run needs: no search for a Python, no uv (a re-run with no network used to fail on a PC that has no Python of its own).
        $venvHealthy = (Test-Path -LiteralPath $venvPy) -and (Test-Python @($venvPy)) -and (Test-Pip $venvPy)
        if ($venvHealthy) {
            Say "   The environment from the last run works ($venv)"
        } elseif ($env:BIMCONTROL_FORCE_UV -ne '1') {
            $candidates = @(@('py', '-3.13'), @('py', '-3.12'), @('py', '-3.11'), @('py', '-3.14'), @('python3.13'), @('python3.12'), @('python3.11'), @('python3.14'), @('python3'), @('python'))
            foreach ($c in $candidates) {
                $found = Get-Command $c[0] -ErrorAction SilentlyContinue
                if (-not $found) { continue }
                if ($found.Source -like '*\WindowsApps\*') { continue }   # the Store stub, not a real Python
                if (Test-Python $c) {
                    $exe = $c[0]; $rest = @($c | Select-Object -Skip 1)
                    $py = (& $exe @rest -c 'import sys; print(sys.executable)').Trim()
                    break
                }
            }
        }
        if ($venvHealthy) {
        } elseif ($py) {
            Say "   Python found at $py"
        } else {
            Say "   There is no Python 3.11 or newer here, so one is being set up inside $homeDir."
            Say '   Nothing else on this computer is changed.'
            if ($arm64) { Say '   This PC has an ARM64 processor: the x64 build of Python is set up (it runs emulated), because one of the libraries (psycopg2, for warehouses) has no ARM64 build.' }
            $uvPython = if ($arm64) { 'cpython-3.12-windows-x86_64' } else { '3.12' }
            $env:UV_UNMANAGED_INSTALL = Join-Path $homeDir 'uv'
            $env:UV_PYTHON_INSTALL_DIR = Join-Path $homeDir 'python'
            $env:UV_PYTHON_INSTALL_REGISTRY = '0'   # uv registers the Pythons it installs in the Windows registry unless told not to: "nothing else on this computer is changed"
            $uvScript = Join-Path $tmp 'uv-install.ps1'
            try { Invoke-WebRequest -UseBasicParsing $uvInstaller -OutFile $uvScript }
            catch { Add-Log $_.Exception.Message; Fail ('Could not download the Python installer (uv) from astral.sh. If your network blocks it, install Python 3.12 (64-bit; the x64 one on an ARM64 PC) from https://www.python.org/downloads/windows/ and run this installer again.') $true }
            if (-not (Invoke-Step 'Installing Python 3.12 (a few minutes, no administrator rights needed)' $shellExe @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $uvScript))) { Fail 'Could not install Python 3.12.' $true }
            $uv = Join-Path $env:UV_UNMANAGED_INSTALL $uvName
            # A script that reported errors can still exit 0, so check it really put uv there.
            if (-not (Test-Path -LiteralPath $uv)) { Fail 'Could not install Python 3.12.' $true }
            if (-not (Invoke-Step 'Installing Python 3.12' $uv @('python', 'install', $uvPython))) { Fail 'Could not install Python 3.12.' $true }
            $py = (& $uv python find $uvPython).Trim()
            if (-not (Test-Python @($py))) { Fail "The Python that was installed ($py) does not work." }
            Say "   Python installed in $homeDir\python"
        }

        # --- BIMControl itself --------------------------------------------------------
        Step 'BIMControl'
        # pip reads the HTTPS_PROXY variable and the proxy address stored in Windows, not a proxy script (PAC) or a proxy that asks for your Windows login: the installer's own downloads can work and pip's not.
        $pipHint = " If your network uses a proxy, pip may not find it (a proxy script or a proxy that asks for your Windows login is not read): set it in this window with  `$env:HTTPS_PROXY = 'http://proxy.example.com:8080'  and run the installer again."

        # A first run that stopped half-way leaves a venv with python.exe and no pip (`venv` makes python.exe before `ensurepip` runs): Test-Python passes it, and every re-run said "No module named pip".
        if ((Test-Path -LiteralPath $venvPy) -and -not $venvHealthy) { Remove-Item -Recurse -Force -LiteralPath $venv }
        if (-not (Test-Path -LiteralPath $venvPy)) {
            if (-not (Invoke-Step "Creating a private environment in $venv" $py @('-m', 'venv', $venv))) { Fail "Could not create a Python environment in $venv." $true }
        }
        # start.py writes .installed-wheel; this installer writes .installed-version. Running one after
        # the other is harmless: the other's stamp does not match and pip reinstalls.
        $stampFile = Join-Path $venv '.installed-version'
        $stamp = "$version|$extras"
        $installed = if (Test-Path -LiteralPath $stampFile) { ([string](Get-Content -LiteralPath $stampFile -Raw)).Trim() } else { '' }          # (an empty file reads as $null)
        $pipArgs = @('-m', 'pip', 'install', '--quiet', '--disable-pip-version-check', '--upgrade')
        if ($src) {
            # A checkout changes without its version changing, so it is always reinstalled.
            if (-not (Invoke-Step 'Installing BIMControl from the checkout (a few minutes the first time)' $venvPy ($pipArgs + "$src[$extras]"))) { Fail ('Installing from the checkout failed.' + $pipHint) $true }
            Set-Content -LiteralPath $stampFile -Value "checkout|$extras" -Encoding ASCII
        } elseif ($installed -ne $stamp) {
            $wheel = Join-Path $tmp $wheelName
            if ($folder) {
                try { Copy-Item -LiteralPath (Join-Path $folder $wheelName) -Destination $wheel } catch { Fail "Could not read $folder\$wheelName." }
            } else {
                Say "   ... Downloading BIMControl $shortVersion"
                try { Invoke-WebRequest -UseBasicParsing "$base/$wheelName" -OutFile $wheel }
                catch { Add-Log $_.Exception.Message; Fail "Could not download $base/$wheelName." $true }
            }
            $got = (Get-FileHash -Algorithm SHA256 -LiteralPath $wheel).Hash.ToLower()
            if ($got -ne $sha.ToLower()) { Fail 'The file is corrupt (checksum mismatch). Download it again.' }
            Say '   The download matches its checksum (this catches a damaged file; it does not say who published it)'
            if (-not (Invoke-Step "Installing BIMControl $shortVersion and its libraries (a few minutes the first time)" $venvPy ($pipArgs + "$wheel[$extras]"))) { Fail ("Installing the app's libraries failed." + $pipHint) $true }
            Set-Content -LiteralPath $stampFile -Value $stamp -Encoding ASCII
        } else {
            Say "   BIMControl $shortVersion is already installed"
        }

        # A command for next time.
        $binDir = Join-Path $homeDir 'bin'
        New-Item -ItemType Directory -Force -Path $binDir | Out-Null
        if ($onWindows) {
            # The launcher holds no path of this machine: it finds the environment beside itself (%~dp0 is its own folder; the install folder is the one above it). The first version wrote the absolute path as
            # ASCII and an accented letter in the user's folder became a '?'; an OEM-encoded one would still lose a letter the console's code page lacks (cp850 has no L with a stroke), and a '%' in a folder name expands to nothing.
            $cmdLines = @('@echo off', 'rem Starts BIMControl. Re-run the installer to update it.', 'setlocal')
            # An installer given its own folder (BIMCONTROL_HOME) says so to the app too: the app keeps its data where this variable says, and in the default folder otherwise.
            if ($env:BIMCONTROL_HOME) { $cmdLines += 'for %%I in ("%~dp0..") do set "BIMCONTROL_HOME=%%~fI"' }
            $cmdLines += 'set "PY=%~dp0..\venv\Scripts\python.exe"'
            $cmdLines += 'if "%~1"=="" ( "%PY%" -m bimcontrol ui ) else ( "%PY%" -m bimcontrol %* )'
            Set-Content -LiteralPath (Join-Path $binDir 'bimcontrol.cmd') -Encoding ASCII -Value $cmdLines
        }

        # --- the command on the PATH -------------------------------------------------------
        # `bimcontrol` is typed in a terminal by the steps the docs and the messages name (warehouse, domo --login, resume), so it has to be a command. The folder goes onto the
        # user's own PATH (the registry key of the user, never the machine's: no administrator rights), never without asking and never without saying so: a question in the console
        # (asked until it is answered yes or no: a no is kept), no console and the line to run is printed. The value is read and written as it is stored (an entry with %USERPROFILE% in it stays one: the .NET call
        # would write it expanded) and the system is told, so that a new window sees it. Off Windows (how this file is tested) the "user PATH" is the file BIMCONTROL_USER_PATH_FILE, if set.
        $pathState = ''   # on = typing it works now; user = it will in a new window; none = the customer was told what to run
        $declined = Join-Path $homeDir '.path-declined'
        $inSession = Add-ToPathValue ([string]$env:PATH) $binDir ([string][IO.Path]::PathSeparator)
        $userPathFile = $env:BIMCONTROL_USER_PATH_FILE
        $canEdit = $onWindows -or $userPathFile
        function Get-UserPath {
            if ($onWindows) {
                $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
                try { if ($k) { return [string]$k.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } else { return '' } } finally { if ($k) { $k.Close() } }
            }
            if (Test-Path -LiteralPath $userPathFile) { return [IO.File]::ReadAllText($userPathFile).Trim() }
            return ''
        }
        function Set-UserPath([string]$Value) {
            if ($onWindows) {
                $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
                try { $k.SetValue('Path', $Value, [Microsoft.Win32.RegistryValueKind]::ExpandString) } finally { $k.Close() }
                try { [Environment]::SetEnvironmentVariable('BIMCONTROL_PATH_CHANGED', $null, 'User') } catch { Add-Log $_.Exception.Message }   # (deleting a variable that is not there still tells the system the environment changed)
            } else {
                [IO.File]::WriteAllText($userPathFile, $Value)
            }
        }
        if ($null -eq $inSession) {
            $pathState = 'on'
        } elseif ($binDir.Contains(';') -or $binDir.Contains('%')) {
            $pathState = 'refused'
            $bad = if ($binDir.Contains(';')) { ';' } else { '%' }          # (`%` would be read as a variable in a value that expands: `100%a%b` is a name Windows replaces)
            Say "   The folder $binDir has a $bad in its name, and this installer writes your PATH as one expanding value, in which ';' ends an entry and '%' starts a variable, so such a folder is not added to it."
        } elseif ($canEdit) {
            $userPath = $null
            try { $userPath = Get-UserPath } catch { Add-Log $_.Exception.Message; Say '   Your PATH could not be read, so it is not changed.' }
            if ($null -eq $userPath) {
                # (nothing more to say: what to do by hand is told below)
            } elseif ($null -eq (Add-ToPathValue $userPath $binDir)) {
                $pathState = 'user'
                Say '   Your PATH already has the BIMControl command.'
            } else {
                $answer = ([string]$env:BIMCONTROL_ADD_TO_PATH).Trim().ToLower()
                switch -regex ($answer) {
                    '^$' { }
                    '^(yes|y|true|1|on)$' { $answer = 'yes' }
                    '^(no|n|false|0|off)$' { $answer = 'no' }
                    default { Say "   BIMCONTROL_ADD_TO_PATH=$($env:BIMCONTROL_ADD_TO_PATH) is not yes or no, so it is ignored."; $answer = '' }
                }
                $console = $false
                try { $console = ([Environment]::UserInteractive -and -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) } catch { }
                if (-not $answer -and $console -and -not (Test-Path -LiteralPath $declined)) {
                    for ($try = 1; $try -le 2 -and -not $answer; $try++) {
                        $reply = $null
                        # (Read-Host throws where there is no one to ask, `powershell -NonInteractive` in a console: that is no answer, not a failed install)
                        try { $reply = Read-Host ("To start BIMControl by typing  bimcontrol  in a terminal, its folder is added to your PATH (the list of folders Windows looks in; only yours, no administrator rights): $binDir" + [Environment]::NewLine + 'Add it? [Y/n]') } catch { Add-Log $_.Exception.Message }
                        if ($null -eq $reply) { $answer = 'later' }
                        elseif ($reply -match '^\s*(|y|yes)\s*$') { $answer = 'yes' }
                        elseif ($reply -match '^\s*(n|no)\s*$') { $answer = 'no'; [IO.File]::WriteAllText($declined, '') }   # (a no is asked once: an update does not ask again)
                        elseif ($try -lt 2) { Say 'Please answer yes or no.' }
                    }
                    if (-not $answer -or $answer -eq 'later') { $answer = 'later'; Say '   Not changed: there was no answer. The installer asks again next time.' }
                }
                if ($answer -eq 'yes') {
                    try {
                        $new = Add-ToPathValue $userPath $binDir
                        Add-Log ('User PATH before: ' + $userPath)          # (what it was, for support: the value is written back as one string)
                        Set-UserPath $new
                        $pathState = 'user'
                        if (Test-Path -LiteralPath $declined) { Remove-Item -LiteralPath $declined -Force -ErrorAction SilentlyContinue }
                        Say "   Added $binDir to your PATH, so that a new terminal window finds  bimcontrol (to undo it: Start menu, 'Edit environment variables for your account', Path, remove that folder)"
                    } catch {
                        Add-Log $_.Exception.Message
                        Say '   Your PATH could not be changed.'
                    }
                }
            }
        }

        $shortcut = ''
        if ($onWindows -and $env:BIMCONTROL_NO_APP -ne '1') {
            # A Start menu shortcut to the windowless Python, with the app's icon, so the app has its own
            # name and icon and the next start is a click. Nothing is downloaded: it points at what was just installed.
            try {
                $lnk = Join-Path ([Environment]::GetFolderPath('Programs')) 'BIMControl.lnk'
                $wsh = New-Object -ComObject WScript.Shell
                $sc = $wsh.CreateShortcut($lnk)
                $sc.TargetPath = $venvPyw
                $sc.Arguments = '-m bimcontrol ui'
                $sc.WorkingDirectory = $homeDir
                $sc.Description = 'Migrate BI dashboards, data and logic to Power BI / Fabric'
                $ico = Join-Path $venv 'Lib\site-packages\bimcontrol\assets\BIMControl.ico'
                if (Test-Path -LiteralPath $ico) { $sc.IconLocation = $ico } else { Add-Log "The icon file was not found: $ico (the shortcut works, with the default icon)" }
                $sc.Save()
                $shortcut = $lnk
                Say '   BIMControl added to the Start menu'
            } catch {
                Add-Log $_.Exception.Message
                Say "   The Start menu shortcut could not be created. It still starts with $(Join-Path $binDir 'bimcontrol.cmd')"
            }
        }

        Say ''
        Say 'All set.'
        if ($shortcut) { Say 'Next time, open BIMControl from the Start menu.' }
        elseif ($pathState -eq 'on') { Say 'Next time, run  bimcontrol' }
        elseif ($pathState -eq 'user') { Say 'Next time, open a new terminal window and run  bimcontrol' }
        else { Say "Next time, run  $(Show-Command (Join-Path $binDir 'bimcontrol'))" }
        if ($shortcut -and $pathState -eq 'user') { Say '   In a new terminal window, typing  bimcontrol  works too.' }
        if ($shortcut -and $pathState -eq 'on') { Say '   In a terminal, typing  bimcontrol  works too.' }
        if ($pathState -eq 'user' -or $pathState -eq 'on') { Say "   (In this window: $(Show-Command (Join-Path $binDir 'bimcontrol')))" }
        elseif ($canEdit -and $pathState -ne 'refused') { Say "To type just  bimcontrol  in a terminal: Start menu, search 'Edit environment variables for your account', choose Path, Edit, New, paste  $binDir  and OK; then open a new terminal window." }
        Say "Your migrations are kept in $homeDir, on this computer."
        if ($env:BIMCONTROL_HOME -and $shortcut) { Say "   The Start menu shortcut cannot carry the folder you chose: it opens BIMControl with its default data folder. To use $homeDir from it, set the environment variable BIMCONTROL_HOME to that folder for your Windows user (the bimcontrol command already does)." }
        Say 'Installing downloaded Python packages from PyPI (and Python from astral.sh if you had none).'
        Say 'Running BIMControl contacts your BI platforms, your warehouse, the converter service and bimigrations.com (a check for a newer version, and BIMDash for the pairing and your journeys).'
        Say 'BIMControl reads the scan EstateScanner made (.estate-scanner\estate.db in your home folder).'

        if ($env:BIMCONTROL_NO_LAUNCH -eq '1') { $global:LASTEXITCODE = 0; return }
        if ($env:BIMCONTROL_CHECK -eq '1') {
            Say ''; Say 'Running the self-test ...'; Say ''
            & $venvPy -m bimcontrol ui --check
            $global:LASTEXITCODE = $LASTEXITCODE
            return
        }
        Say ''; Say 'Starting BIMControl ...'; Say ''
        # Its own process, in a console of its own (python.exe, not pythonw.exe) so that a startup failure
        # or "opened in your browser instead" is readable; this installer's window can be closed.
        Start-Process -FilePath $venvPy -ArgumentList '-m bimcontrol ui' -WorkingDirectory $homeDir
        $global:LASTEXITCODE = 0
    }
    catch {
        Say ''
        Write-Host ('BIMControl cannot be installed: ' + $_.Exception.Message) -ForegroundColor Red
        if ($state.Tail) {
            Say ''; Say ('--- last lines of ' + $log + ' ---')
            Get-Content -LiteralPath $log -Tail 15 -Encoding UTF8 | ForEach-Object { Say $_ }
        }
        Say ''
        $global:LASTEXITCODE = 1
    }
    finally {
        foreach ($name in $savedEnv.Keys) { [Environment]::SetEnvironmentVariable($name, $savedEnv[$name], 'Process') }
        Remove-Item -Recurse -Force -LiteralPath $tmp -ErrorAction SilentlyContinue
    }
}

Install-BIMControl -ScriptDir $PSScriptRoot
# Run as a file (-File), hand the result to whoever started it; under `irm | iex`
# there is no file, and exit here would close the user's own terminal.
if ($PSCommandPath) { exit $global:LASTEXITCODE }
