# ===============================================
# COMPLETE MADHUSHALA INSTALLATION SCRIPT
# Download → Extract → Install → Configure
# ===============================================

# ===== CONFIGURATION =====
$logFile = "C:\temp\complete_install.log"
if (-not (Test-Path "C:\temp")) { New-Item -ItemType Directory -Path "C:\temp" -Force | Out-Null }

# FTP Configuration
$ftpUrl = "ftp://13.235.37.46/Madhushala%20Installer.rar"
$ftpUser = "ftpuser1"
$ftpPass = "A1Kmh9lF4Wsb"
$downloadDir = "C:\temp"
$extractDir = "C:\"

# ===== LOG FUNCTION =====
function Log { 
    param($msg, [string]$type = "INFO")
    $timestamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $line = "$timestamp [$type] $msg"
    Write-Host $line
    "$timestamp – $msg" | Out-File $logFile -Append
}

"=== COMPLETE MADHUSHALA INSTALLATION STARTED ===" | Out-File $logFile -Force
Log "Starting Complete Installation Process"

# ===== ELEVATE TO ADMIN =====
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Log "Requesting Administrator privileges..." "WARN"
    Start-Process PowerShell.exe -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Log "Running with Administrator privileges" "SUCCESS"

# ============================================================================
# PHASE 1: DOWNLOAD RAR FILE FROM FTP
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 1: DOWNLOADING MADHUSHALA INSTALLER"
Log "========================================="

$rarFile = ""
$skipDownload = $false

try {
    Log "Connecting to FTP server: $ftpUrl"
    Set-Location $downloadDir
    
    # Check if already downloaded
    $existingRar = Get-ChildItem -Path $downloadDir -Filter "*.rar" -ErrorAction SilentlyContinue | Select-Object -First 1
    
    if ($existingRar -and $existingRar.Length -gt 1MB) {
        Log "RAR file already exists: $($existingRar.FullName)" "INFO"
        $rarFile = $existingRar.FullName
        
        $response = Read-Host "Re-download the file? (Y/N)"
        if ($response -eq 'Y' -or $response -eq 'y') {
            Remove-Item $rarFile -Force
            Log "Deleted existing RAR file. Starting fresh download..."
            $rarFile = ""
        } else {
            Log "Using existing RAR file" "SUCCESS"
            $skipDownload = $true
        }
    }
    
    if (-not $skipDownload) {
        Log "Starting FTP download using curl..."
        Log "This may take several minutes depending on file size and network speed..."
        
        # Build curl command
        $curlCmd = "curl -u $ftpUser`:$ftpPass -O `"$ftpUrl`""
        Log "Executing download command..."
        
        # Execute curl and capture output
        $curlOutput = cmd /c $curlCmd 2>&1
        Add-Content -Path $logFile -Value $curlOutput
        
        Start-Sleep -Seconds 3
        
        # Detect downloaded file
        $rarFiles = Get-ChildItem -Path $downloadDir -Filter "*.rar" -ErrorAction SilentlyContinue
        if ($rarFiles.Count -eq 0) { 
            Log "No RAR file found after download attempt" "ERROR"
            Log "Curl output: $curlOutput" "ERROR"
            throw "RAR file not found after download. Check FTP credentials or network connection."
        }
        
        $rarFile = $rarFiles[0].FullName
        $fileSize = [math]::Round($rarFiles[0].Length / 1MB, 2)
        
        if ($fileSize -lt 1) {
            Log "Downloaded file is too small ($fileSize MB). Download may have failed." "ERROR"
            throw "Downloaded file appears incomplete or corrupted."
        }
        
        Log "✓ Download completed successfully" "SUCCESS"
        Log "  File: $rarFile"
        Log "  Size: $fileSize MB"
    }
    
} catch {
    Log "✗ FTP download failed: $($_.Exception.Message)" "ERROR"
    Write-Host "`nPress any key to exit..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

# ============================================================================
# PHASE 2: EXTRACT RAR FILE TO C:\
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 2: EXTRACTING MADHUSHALA INSTALLER"
Log "========================================="

# Validate RAR file exists before extraction
if (-not $rarFile -or -not (Test-Path $rarFile)) {
    Log "✗ ERROR: RAR file not found. Cannot proceed with extraction." "ERROR"
    Write-Host "`nPress any key to exit..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Log "RAR file to extract: $rarFile"

try {
    Log "Checking for extraction tools (7-Zip or WinRAR)..."
    
    $sevenZip = "${env:ProgramFiles}\7-Zip\7z.exe"
    $winRAR = "${env:ProgramFiles}\WinRAR\WinRAR.exe"
    
    if (Test-Path $sevenZip) {
        Log "Using 7-Zip for extraction" "INFO"
        $cmd = "`"$sevenZip`" x `"$rarFile`" -o`"$extractDir`" -y"
    } elseif (Test-Path $winRAR) {
        Log "Using WinRAR for extraction" "INFO"
        $cmd = "`"$winRAR`" x -y `"$rarFile`" `"$extractDir`""
    } else {
        throw "Neither 7-Zip nor WinRAR found. Please install 7-Zip or WinRAR to extract the files."
    }
    
    Log "Starting extraction to $extractDir..."
    Log "This may take several minutes depending on file size..."
    
    $output = cmd /c $cmd 2>&1
    Add-Content -Path $logFile -Value $output
    
    Start-Sleep -Seconds 5
    
    # Check for nested folder structure and flatten if needed
    $nestedFolder = Join-Path $extractDir "Madhushala Installer\Madhushala Installer"
    if (Test-Path $nestedFolder) {
        Log "Detected nested folder structure - flattening..." "WARN"
        Get-ChildItem "$nestedFolder" -Recurse | Move-Item -Destination "C:\Madhushala Installer\" -Force
        Remove-Item -Recurse -Force $nestedFolder -ErrorAction SilentlyContinue
        Log "Folder structure flattened successfully"
    }
    
    # Validate extraction
    $madhushalaPath = "C:\Madhushala Installer"
    if (Test-Path $madhushalaPath) {
        $extractedFiles = Get-ChildItem -Path $madhushalaPath -Recurse -ErrorAction SilentlyContinue
        Log "✓ Extraction completed successfully" "SUCCESS"
        Log "  Location: $madhushalaPath"
        Log "  Files extracted: $($extractedFiles.Count)"
    } else {
        throw "Madhushala Installer folder not found after extraction"
    }
    
} catch {
    Log "✗ Extraction failed: $($_.Exception.Message)" "ERROR"
    Write-Host "`nPress any key to exit..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Log ""
Log "========================================="
Log "PHASE 1 & 2 COMPLETED - STARTING SOFTWARE INSTALLATION"
Log "========================================="
Start-Sleep -Seconds 3

# ===== UPDATE INSTALLER PATHS =====
$installDir = "C:\temp"
$sqlSrc = "$installDir\SQLEXPR_x64_ENU.exe"
$ssmsSrc = "$installDir\SQLManagementStudio_x64_ENU.exe"
$crystalMsi = "$installDir\CRRuntime_32bit_13_0_12.msi"

# Database backup paths
$newClientBackupPath = "C:\Madhushala Installer\Database\barmanager_Newclient\barmanager.bak"
$clientBackupPath = "C:\Madhushala Installer\Database\Client Backup\barmanager.bak"

# Download URLs
$sqlUrl = "https://download.microsoft.com/download/E/A/E/EAE6F7FC-767A-4038-A954-49B8B05D04EB/Express%2064BIT/SQLEXPR_x64_ENU.exe"
$ssmsUrl = "https://download.microsoft.com/download/E/A/E/EAE6F7FC-767A-4038-A954-49B8B05D04EB/MgmtStudio%2064BIT/SQLManagementStudio_x64_ENU.exe"
$crystalUrl = "https://downloads.i-theses.com/component/downloads/?task=download_file&fileid=1014&no_html=1"

# ============================================================================
# PHASE 3: CHECK AND INSTALL SQL SERVER 2014 EXPRESS
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 3: SQL SERVER 2014 EXPRESS INSTALLATION"
Log "========================================="

$sqlService = Get-Service -Name "MSSQL`$SQLEXPRESS" -ErrorAction SilentlyContinue
if (-not $sqlService) {
    $sqlServices = Get-Service | Where-Object { $_.Name -like "*SQL*" -and $_.Name -like "*EXPRESS*" }
    if ($sqlServices) {
        Log "SQL Server Express service found: $($sqlServices[0].Name). Skipping installation."
        $sqlService = $sqlServices[0]
    }
}

if ($sqlService) {
    Log "✓ SQL Server 2014 Express is ALREADY INSTALLED" "SUCCESS"
    Log "  Service Name: $($sqlService.Name)"
    Log "  Status: $($sqlService.Status)"
    Log "  SKIPPING SQL SERVER INSTALLATION"
} else {
    Log "SQL Server 2014 Express NOT FOUND. Starting installation..." "WARN"
    
    # Download SQL Server if needed
    if (-not (Test-Path $sqlSrc)) {
        Log "Downloading SQL Server installer (approximately 820 MB)..."
        try {
            $webClient = New-Object System.Net.WebClient
            $webClient.DownloadFile($sqlUrl, $sqlSrc)
            Log "SQL Server installer downloaded successfully." "SUCCESS"
        } catch {
            Log "ERROR: Failed to download SQL Server installer: $($_.Exception.Message)" "ERROR"
            try {
                Invoke-WebRequest -Uri $sqlUrl -OutFile $sqlSrc -UseBasicParsing
                Log "SQL Server installer downloaded successfully (alternative method)." "SUCCESS"
            } catch {
                Log "ERROR: Failed to download SQL Server installer with both methods." "ERROR"
            }
        }
    } else {
        Log "SQL Server installer already exists at: $sqlSrc"
    }
    
    if (Test-Path $sqlSrc) {
        try {
            Log "Starting SQL Server 2014 Express installation..."
            
            $sqlExtractDir = "C:\SQL2014Extract"
            if (Test-Path $sqlExtractDir) { Remove-Item -Recurse -Force $sqlExtractDir }
            
            Log "Extracting SQL Server installer..."
            Start-Process -FilePath $sqlSrc -ArgumentList "/x:$sqlExtractDir", "/q" -Wait
            $sqlSetup = Join-Path $sqlExtractDir "SETUP.EXE"

            if (Test-Path $sqlSetup) {
                $args = @(
                    "/QUIETSIMPLE",
                    "/IACCEPTSQLSERVERLICENSETERMS",
                    "/ACTION=Install",
                    "/UPDATEENABLED=False",
                    "/FEATURES=SQLENGINE,SSMS,ADV_SSMS,CONN,BC,SDK,Tools",
                    "/INSTANCENAME=SQLEXPRESS",
                    "/INSTANCEID=SQLEXPRESS",
                    "/SQLSVCACCOUNT=`"NT SERVICE\MSSQL`$SQLEXPRESS`"",
                    "/SQLSVCSTARTUPTYPE=Automatic",
                    "/AGTSVCACCOUNT=`"NT SERVICE\SQLSERVERAGENT`"",
                    "/AGTSVCSTARTUPTYPE=Disabled",
                    "/SQLSYSADMINACCOUNTS=`"BUILTIN\Administrators`"",
                    "/SECURITYMODE=SQL",
                    "/SAPWD=`"123`"",
                    "/TCPENABLED=1",
                    "/NPENABLED=1"
                )
                
                Log "Executing SQL Server setup (this may take 15-30 minutes)..."
                Log "Please be patient - installation is in progress..."
                $process = Start-Process -FilePath $sqlSetup -ArgumentList $args -Wait -PassThru
                
                if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010) {
                    Log "✓ SQL Server 2014 Express installed successfully! Exit Code: $($process.ExitCode)" "SUCCESS"
                    Start-Sleep -Seconds 30
                } else {
                    Log "✗ SQL Server installation failed. Exit Code: $($process.ExitCode)" "ERROR"
                }
            }
            
            if (Test-Path $sqlExtractDir) { Remove-Item -Recurse -Force $sqlExtractDir }
            
        } catch {
            Log "SQL Server installation error: $($_.Exception.Message)" "ERROR"
        }
    }
}

Start-Sleep -Seconds 5

# ============================================================================
# PHASE 4: CHECK AND INSTALL SQL SERVER MANAGEMENT STUDIO 2014
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 4: SQL SERVER MANAGEMENT STUDIO 2014 INSTALLATION"
Log "========================================="

$ssmsPath1 = "C:\Program Files (x86)\Microsoft SQL Server\120\Tools\Binn\ManagementStudio\Ssms.exe"
$ssmsPath2 = "C:\Program Files\Microsoft SQL Server\120\Tools\Binn\ManagementStudio\Ssms.exe"

if ((Test-Path $ssmsPath1) -or (Test-Path $ssmsPath2)) {
    Log "✓ SQL Server Management Studio 2014 is ALREADY INSTALLED" "SUCCESS"
    if (Test-Path $ssmsPath1) { Log "  Location: $ssmsPath1" }
    if (Test-Path $ssmsPath2) { Log "  Location: $ssmsPath2" }
    Log "  SKIPPING SSMS INSTALLATION"
} else {
    Log "SSMS 2014 NOT FOUND. Starting installation..." "WARN"
    
    # Download SSMS if needed
    if (-not (Test-Path $ssmsSrc)) {
        Log "Downloading SSMS installer (approximately 700 MB)..."
        try {
            $webClient = New-Object System.Net.WebClient
            $webClient.DownloadFile($ssmsUrl, $ssmsSrc)
            Log "SSMS installer downloaded successfully." "SUCCESS"
        } catch {
            Log "ERROR: Failed to download SSMS installer: $($_.Exception.Message)" "ERROR"
            try {
                Invoke-WebRequest -Uri $ssmsUrl -OutFile $ssmsSrc -UseBasicParsing
                Log "SSMS installer downloaded successfully (alternative method)." "SUCCESS"
            } catch {
                Log "ERROR: Failed to download SSMS installer with both methods." "ERROR"
            }
        }
    } else {
        Log "SSMS installer already exists at: $ssmsSrc"
    }
    
    if (Test-Path $ssmsSrc) {
        try {
            Log "Starting SSMS 2014 installation..."
            
            $ssmsExtractDir = "C:\SSMS2014Extract"
            if (Test-Path $ssmsExtractDir) { Remove-Item -Recurse -Force $ssmsExtractDir }
            
            Log "Extracting SSMS installer..."
            Start-Process -FilePath $ssmsSrc -ArgumentList "/x:$ssmsExtractDir", "/q" -Wait
            $ssmsSetup = Join-Path $ssmsExtractDir "SETUP.EXE"

            if (Test-Path $ssmsSetup) {
                $args = @(
                    "/QUIETSIMPLE",
                    "/IACCEPTSQLSERVERLICENSETERMS",
                    "/ACTION=Install",
                    "/FEATURES=SSMS,ADV_SSMS",
                    "/INSTANCENAME=SQLEXPRESS",
                    "/INSTANCEID=SQLEXPRESS"
                )
                
                Log "Executing SSMS setup (this may take 15-30 minutes)..."
                Log "Please be patient - installation is in progress..."
                $process = Start-Process -FilePath $ssmsSetup -ArgumentList $args -Wait -PassThru
                
                if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010) {
                    Log "✓ SSMS 2014 installed successfully! Exit Code: $($process.ExitCode)" "SUCCESS"
                } else {
                    Log "✗ SSMS installation failed. Exit Code: $($process.ExitCode)" "ERROR"
                }
            }
            
            if (Test-Path $ssmsExtractDir) { Remove-Item -Recurse -Force $ssmsExtractDir }
            
        } catch {
            Log "SSMS installation error: $($_.Exception.Message)" "ERROR"
        }
    }
}

Start-Sleep -Seconds 5

# ============================================================================
# PHASE 5: CHECK AND INSTALL SAP CRYSTAL REPORTS RUNTIME
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 5: SAP CRYSTAL REPORTS RUNTIME INSTALLATION"
Log "========================================="

$crInstalled = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*SAP Crystal Reports runtime*" }

if ($crInstalled) {
    Log "✓ SAP Crystal Reports Runtime is ALREADY INSTALLED" "SUCCESS"
    Log "  Name: $($crInstalled.Name)"
    Log "  Version: $($crInstalled.Version)"
    Log "  SKIPPING CRYSTAL REPORTS INSTALLATION"
} else {
    Log "SAP Crystal Reports Runtime NOT FOUND. Starting installation..." "WARN"
    
    # Download Crystal Reports if needed
    if (-not (Test-Path $crystalMsi)) {
        Log "Downloading Crystal Reports installer..."
        try {
            $webClient = New-Object System.Net.WebClient
            $webClient.DownloadFile($crystalUrl, $crystalMsi)
            Log "Crystal Reports installer downloaded successfully." "SUCCESS"
        } catch {
            Log "ERROR: Failed to download Crystal Reports installer: $($_.Exception.Message)" "ERROR"
            try {
                Invoke-WebRequest -Uri $crystalUrl -OutFile $crystalMsi -UseBasicParsing
                Log "Crystal Reports installer downloaded successfully (alternative method)." "SUCCESS"
            } catch {
                Log "ERROR: Failed to download Crystal Reports installer with both methods." "ERROR"
            }
        }
    } else {
        Log "Crystal Reports installer already exists at: $crystalMsi"
    }
    
    if (Test-Path $crystalMsi) {
        try {
            Log "Starting SAP Crystal Reports Runtime installation..."
            
            $msiArgs = @(
                "/i",
                "`"$crystalMsi`"",
                "/qn",
                "/norestart",
                "REBOOT=ReallySuppress",
                "ALLUSERS=1",
                "/l*v",
                "`"C:\temp\crystal_msi_install.log`""
            )
            
            Log "Executing Crystal Reports MSI installation (this may take 5-10 minutes)..."
            $process = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -Wait -PassThru
            
            if ($process.ExitCode -eq 0) {
                Log "✓ SAP Crystal Reports Runtime installed successfully. Exit Code: 0" "SUCCESS"
            } elseif ($process.ExitCode -eq 3010) {
                Log "✓ SAP Crystal Reports Runtime installed successfully. Exit Code: 3010 (Restart may be required)" "SUCCESS"
            } else {
                Log "✗ SAP Crystal Reports installation failed. Exit Code: $($process.ExitCode)" "ERROR"
            }
            
        } catch {
            Log "SAP Crystal Reports installation error: $($_.Exception.Message)" "ERROR"
        }
    }
}

Start-Sleep -Seconds 5

# ============================================================================
# PHASE 6: CHECK AND RESTORE DATABASE
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 6: DATABASE RESTORE"
Log "========================================="

# Function to check if database exists
function Test-DatabaseExists {
    param([string]$DatabaseName = "barmanager")
    
    try {
        $serverInstance = ".\SQLEXPRESS"
        $connectionString = "Server=$serverInstance;Database=master;Integrated Security=True;Connection Timeout=5;"
        
        $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
        $connection.Open()
        
        $query = "SELECT COUNT(*) FROM sys.databases WHERE name = N'$DatabaseName'"
        $command = $connection.CreateCommand()
        $command.CommandText = $query
        $result = $command.ExecuteScalar()
        
        $connection.Close()
        
        return ($result -gt 0)
    } catch {
        Log "Could not check database existence: $($_.Exception.Message)" "WARN"
        return $false
    }
}

# Function to restore database
function Restore-Database {
    param(
        [string]$BackupPath,
        [string]$DatabaseName = "barmanager"
    )
    
    try {
        Log "Starting database restore from: $BackupPath"
        
        if (-not (Test-Path $BackupPath)) {
            Log "ERROR: Backup file not found at: $BackupPath" "ERROR"
            return $false
        }
        
        Log "Backup file found. Size: $([math]::Round((Get-Item $BackupPath).Length / 1MB, 2)) MB"
        
        $serverInstance = ".\SQLEXPRESS"
        $connectionString = "Server=$serverInstance;Database=master;Integrated Security=True;"
        
        # Get logical file names from backup
        Log "Reading backup file information..."
        $fileListQuery = "RESTORE FILELISTONLY FROM DISK = N'$BackupPath'"
        
        $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $fileListQuery
        $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($command)
        $dataset = New-Object System.Data.DataSet
        $adapter.Fill($dataset) | Out-Null
        $connection.Close()
        
        $logicalDataName = $dataset.Tables[0].Rows[0]["LogicalName"]
        $logicalLogName = $dataset.Tables[0].Rows[1]["LogicalName"]
        
        Log "Logical Data File: $logicalDataName"
        Log "Logical Log File: $logicalLogName"
        
        # Set target paths for data and log files
        $dataPath = "C:\Program Files\Microsoft SQL Server\MSSQL12.SQLEXPRESS\MSSQL\DATA\$DatabaseName.mdf"
        $logPath = "C:\Program Files\Microsoft SQL Server\MSSQL12.SQLEXPRESS\MSSQL\DATA\${DatabaseName}_log.ldf"
        
        # Drop database if exists
        Log "Dropping existing database if present..."
        $dropQuery = @"
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'$DatabaseName')
BEGIN
    ALTER DATABASE [$DatabaseName] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [$DatabaseName];
END
"@
        
        $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $dropQuery
        $command.ExecuteNonQuery() | Out-Null
        $connection.Close()
        
        Log "Executing database restore..."
        
        # Restore database
        $restoreQuery = @"
RESTORE DATABASE [$DatabaseName]
FROM DISK = N'$BackupPath'
WITH FILE = 1,
MOVE N'$logicalDataName' TO N'$dataPath',
MOVE N'$logicalLogName' TO N'$logPath',
NOUNLOAD, REPLACE, STATS = 10
"@
        
        $connection = New-Object System.Data.SqlClient.SqlConnection($connectionString)
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandTimeout = 600
        $command.CommandText = $restoreQuery
        $command.ExecuteNonQuery() | Out-Null
        $connection.Close()
        
        Log "✓ Database '$DatabaseName' restored successfully from: $BackupPath" "SUCCESS"
        return $true
        
    } catch {
        Log "✗ ERROR during database restore: $($_.Exception.Message)" "ERROR"
        return $false
    }
}

# Check if database exists
$databaseExists = Test-DatabaseExists -DatabaseName "barmanager"

if ($databaseExists) {
    Log "✓ Database 'barmanager' is ALREADY PRESENT" "SUCCESS"
    Log "  SKIPPING DATABASE RESTORE"
    $restoreSuccess = $true
} else {
    Log "Database 'barmanager' NOT FOUND. Starting restore process..." "WARN"
    
    # Create GUI form for database selection
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Database Restore"
    $form.Size = New-Object System.Drawing.Size(500, 250)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false

    # Label
    $label = New-Object System.Windows.Forms.Label
    $label.Location = New-Object System.Drawing.Point(50, 30)
    $label.Size = New-Object System.Drawing.Size(400, 40)
    $label.Text = "What DATABASE do you want to RESTORE?"
    $label.Font = New-Object System.Drawing.Font("Arial", 12, [System.Drawing.FontStyle]::Bold)
    $label.TextAlign = "MiddleCenter"
    $form.Controls.Add($label)

    # Button 1 - New Client Database
    $btnNewClient = New-Object System.Windows.Forms.Button
    $btnNewClient.Location = New-Object System.Drawing.Point(75, 90)
    $btnNewClient.Size = New-Object System.Drawing.Size(150, 50)
    $btnNewClient.Text = "Newclient_Database"
    $btnNewClient.Font = New-Object System.Drawing.Font("Arial", 10)
    $btnNewClient.Add_Click({
        $form.DialogResult = [System.Windows.Forms.DialogResult]::Yes
        $form.Close()
    })
    $form.Controls.Add($btnNewClient)

    # Button 2 - Client Backup Database
    $btnClientBackup = New-Object System.Windows.Forms.Button
    $btnClientBackup.Location = New-Object System.Drawing.Point(275, 90)
    $btnClientBackup.Size = New-Object System.Drawing.Size(150, 50)
    $btnClientBackup.Text = "ClientBackup_Database"
    $btnClientBackup.Font = New-Object System.Drawing.Font("Arial", 10)
    $btnClientBackup.Add_Click({
        $form.DialogResult = [System.Windows.Forms.DialogResult]::No
        $form.Close()
    })
    $form.Controls.Add($btnClientBackup)

    # Show form and get result
    Log "Displaying database selection dialog..."
    $result = $form.ShowDialog()

    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
        Log "User selected: New Client Database"
        $restoreSuccess = Restore-Database -BackupPath $newClientBackupPath
    } elseif ($result -eq [System.Windows.Forms.DialogResult]::No) {
        Log "User selected: Client Backup Database"
        $restoreSuccess = Restore-Database -BackupPath $clientBackupPath
    } else {
        Log "User cancelled database restore." "WARN"
        $restoreSuccess = $false
    }

    if ($restoreSuccess) {
        [System.Windows.Forms.MessageBox]::Show("Database restored successfully!", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    } else {
        [System.Windows.Forms.MessageBox]::Show("Database restore failed. Check log file at C:\temp\complete_install.log", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    }
}

Start-Sleep -Seconds 5

# ============================================================================
# PHASE 7: APPLICATION SHORTCUT & LAUNCH
# ============================================================================
Log ""
Log "========================================="
Log "PHASE 7: APPLICATION SHORTCUT & LAUNCH"
Log "========================================="

# Load Windows Forms if not already loaded
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Application paths
$madhushalaExePath = "C:\Madhushala Installer\Setup\Madhushala Setup Files\Madhushala Ultimate.exe"
$resturentExePath = "C:\Madhushala Installer\Setup\Resturent Setup files\Madhushala Restro.exe"

# Function to create desktop shortcut
function Create-DesktopShortcut {
    param(
        [string]$TargetPath,
        [string]$ShortcutName
    )
    
    try {
        if (-not (Test-Path $TargetPath)) {
            Log "ERROR: Application not found at: $TargetPath" "ERROR"
            return $false
        }
        
        $WshShell = New-Object -ComObject WScript.Shell
        $desktopPath = [System.Environment]::GetFolderPath('Desktop')
        $shortcutPath = Join-Path $desktopPath "$ShortcutName.lnk"
        
        $shortcut = $WshShell.CreateShortcut($shortcutPath)
        $shortcut.TargetPath = $TargetPath
        $shortcut.WorkingDirectory = Split-Path $TargetPath
        $shortcut.WindowStyle = 1
        $shortcut.Description = $ShortcutName
        $shortcut.Save()
        
        Log "Desktop shortcut created: $shortcutPath" "SUCCESS"
        return $true
        
    } catch {
        Log "ERROR creating shortcut: $($_.Exception.Message)" "ERROR"
        return $false
    }
}

# Function to create Start Menu shortcut
function Create-StartMenuShortcut {
    param(
        [string]$TargetPath,
        [string]$ShortcutName
    )
    
    try {
        if (-not (Test-Path $TargetPath)) {
            return $false
        }
        
        $WshShell = New-Object -ComObject WScript.Shell
        $startMenuPath = [System.Environment]::GetFolderPath('StartMenu')
        $programsPath = Join-Path $startMenuPath "Programs"
        $shortcutPath = Join-Path $programsPath "$ShortcutName.lnk"
        
        $shortcut = $WshShell.CreateShortcut($shortcutPath)
        $shortcut.TargetPath = $TargetPath
        $shortcut.WorkingDirectory = Split-Path $TargetPath
        $shortcut.WindowStyle = 1
        $shortcut.Description = $ShortcutName
        $shortcut.Save()
        
        Log "Start Menu shortcut created: $shortcutPath" "SUCCESS"
        return $true
        
    } catch {
        Log "ERROR creating Start Menu shortcut: $($_.Exception.Message)" "ERROR"
        return $false
    }
}

# Function to launch application
function Launch-Application {
    param(
        [string]$ExePath,
        [string]$AppName
    )
    
    try {
        if (-not (Test-Path $ExePath)) {
            Log "ERROR: Application not found at: $ExePath" "ERROR"
            [System.Windows.Forms.MessageBox]::Show("Application not found at:`n$ExePath", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
            return $false
        }
        
        Log "Launching application: $AppName"
        Start-Process -FilePath $ExePath
        Log "Application launched successfully: $AppName" "SUCCESS"
        return $true
        
    } catch {
        Log "ERROR launching application: $($_.Exception.Message)" "ERROR"
        [System.Windows.Forms.MessageBox]::Show("Failed to launch application:`n$($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
        return $false
    }
}

# Create GUI form for software selection
$formApp = New-Object System.Windows.Forms.Form
$formApp.Text = "Software Installation"
$formApp.Size = New-Object System.Drawing.Size(550, 250)
$formApp.StartPosition = "CenterScreen"
$formApp.FormBorderStyle = "FixedDialog"
$formApp.MaximizeBox = $false
$formApp.MinimizeBox = $false

# Label
$labelApp = New-Object System.Windows.Forms.Label
$labelApp.Location = New-Object System.Drawing.Point(50, 30)
$labelApp.Size = New-Object System.Drawing.Size(450, 40)
$labelApp.Text = "What software do you want to Installation?"
$labelApp.Font = New-Object System.Drawing.Font("Arial", 12, [System.Drawing.FontStyle]::Bold)
$labelApp.TextAlign = "MiddleCenter"
$formApp.Controls.Add($labelApp)

# Button 1 - Madhushala Software
$btnMadhushala = New-Object System.Windows.Forms.Button
$btnMadhushala.Location = New-Object System.Drawing.Point(75, 90)
$btnMadhushala.Size = New-Object System.Drawing.Size(150, 50)
$btnMadhushala.Text = "Madhushala Software"
$btnMadhushala.Font = New-Object System.Drawing.Font("Arial", 10)
$btnMadhushala.Add_Click({
    $formApp.Tag = "Madhushala"
    $formApp.DialogResult = [System.Windows.Forms.DialogResult]::Yes
    $formApp.Close()
})
$formApp.Controls.Add($btnMadhushala)

# Button 2 - Resturent Software
$btnResturent = New-Object System.Windows.Forms.Button
$btnResturent.Location = New-Object System.Drawing.Point(325, 90)
$btnResturent.Size = New-Object System.Drawing.Size(150, 50)
$btnResturent.Text = "Resturent Software"
$btnResturent.Font = New-Object System.Drawing.Font("Arial", 10)
$btnResturent.Add_Click({
    $formApp.Tag = "Resturent"
    $formApp.DialogResult = [System.Windows.Forms.DialogResult]::No
    $formApp.Close()
})
$formApp.Controls.Add($btnResturent)

# Show form and get result
Log "Displaying software selection dialog..."
$resultApp = $formApp.ShowDialog()

$shortcutSuccess = $false
$launchSuccess = $false

if ($resultApp -eq [System.Windows.Forms.DialogResult]::Yes) {
    Log "User selected: Madhushala Software"
    Log "Application path: $madhushalaExePath"
    
    # Create shortcuts
    Log "Creating desktop shortcut for Madhushala Ultimate..."
    $desktopShortcut = Create-DesktopShortcut -TargetPath $madhushalaExePath -ShortcutName "Madhushala Ultimate"
    
    Log "Creating Start Menu shortcut for Madhushala Ultimate..."
    $startMenuShortcut = Create-StartMenuShortcut -TargetPath $madhushalaExePath -ShortcutName "Madhushala Ultimate"
    
    $shortcutSuccess = $desktopShortcut -or $startMenuShortcut
    
    # Launch application
    if ($shortcutSuccess) {
        Start-Sleep -Seconds 2
        $launchSuccess = Launch-Application -ExePath $madhushalaExePath -AppName "Madhushala Ultimate"
    }
    
} elseif ($resultApp -eq [System.Windows.Forms.DialogResult]::No) {
    Log "User selected: Resturent Software"
    Log "Application path: $resturentExePath"
    
    # Create shortcuts
    Log "Creating desktop shortcut for Madhushala Restro..."
    $desktopShortcut = Create-DesktopShortcut -TargetPath $resturentExePath -ShortcutName "Madhushala Restro"
    
    Log "Creating Start Menu shortcut for Madhushala Restro..."
    $startMenuShortcut = Create-StartMenuShortcut -TargetPath $resturentExePath -ShortcutName "Madhushala Restro"
    
    $shortcutSuccess = $desktopShortcut -or $startMenuShortcut
    
    # Launch application
    if ($shortcutSuccess) {
        Start-Sleep -Seconds 2
        $launchSuccess = Launch-Application -ExePath $resturentExePath -AppName "Madhushala Restro"
    }
    
} else {
    Log "User cancelled software installation." "WARN"
}

if ($shortcutSuccess -and $launchSuccess) {
    [System.Windows.Forms.MessageBox]::Show("Application shortcuts created and software launched successfully!", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
} elseif ($shortcutSuccess) {
    [System.Windows.Forms.MessageBox]::Show("Application shortcuts created successfully!", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
} else {
    Log "Application shortcut creation or launch failed." "WARN"
}

# ============================================================================
# INSTALLATION SUMMARY
# ============================================================================
Log ""
Log "========================================="
Log "INSTALLATION SUMMARY"
Log "========================================="

# Check SQL Server
$sqlSvc = Get-Service -Name "MSSQL`$SQLEXPRESS" -ErrorAction SilentlyContinue
if ($sqlSvc) {
    Log "✓ SQL Server 2014 Express: INSTALLED" "SUCCESS"
    Log "  Instance Name: SQLEXPRESS"
    Log "  Connection: .\SQLEXPRESS or localhost\SQLEXPRESS"
    Log "  SA Password: 123"
} else {
    Log "✗ SQL Server 2014 Express: NOT INSTALLED" "ERROR"
}

# Check SSMS
$ssmsPath1 = "C:\Program Files (x86)\Microsoft SQL Server\120\Tools\Binn\ManagementStudio\Ssms.exe"
$ssmsPath2 = "C:\Program Files\Microsoft SQL Server\120\Tools\Binn\ManagementStudio\Ssms.exe"
if ((Test-Path $ssmsPath1) -or (Test-Path $ssmsPath2)) {
    Log "✓ SQL Server Management Studio 2014: INSTALLED" "SUCCESS"
    Log "  Location: Start Menu > Microsoft SQL Server 2014"
} else {
    Log "✗ SQL Server Management Studio 2014: NOT INSTALLED" "ERROR"
}

# Check Crystal Reports
$crCheck = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*SAP Crystal Reports runtime*" }
if ($crCheck) {
    Log "✓ SAP Crystal Reports Runtime: INSTALLED" "SUCCESS"
    Log "  Version: $($crCheck.Version)"
} else {
    Log "✗ SAP Crystal Reports Runtime: NOT INSTALLED" "ERROR"
}

# Check Database
$dbExists = Test-DatabaseExists -DatabaseName "barmanager"
if ($dbExists) {
    Log "✓ Database 'barmanager': EXISTS" "SUCCESS"
} else {
    Log "✗ Database 'barmanager': NOT FOUND" "ERROR"
}

# Check Application Shortcuts
$madhushalaShortcut = Join-Path ([System.Environment]::GetFolderPath('Desktop')) "Madhushala Ultimate.lnk"
$resturentShortcut = Join-Path ([System.Environment]::GetFolderPath('Desktop')) "Madhushala Restro.lnk"

if ((Test-Path $madhushalaShortcut) -or (Test-Path $resturentShortcut)) {
    Log "✓ Application Shortcuts: CREATED" "SUCCESS"
    if (Test-Path $madhushalaShortcut) { Log "  - Madhushala Ultimate (Desktop)" }
    if (Test-Path $resturentShortcut) { Log "  - Madhushala Restro (Desktop)" }
} else {
    Log "✗ Application Shortcuts: NOT CREATED" "ERROR"
}

# Check Madhushala Installer Files
if (Test-Path "C:\Madhushala Installer") {
    Log "✓ Madhushala Installer Files: EXTRACTED" "SUCCESS"
    Log "  Location: C:\Madhushala Installer"
} else {
    Log "✗ Madhushala Installer Files: NOT FOUND" "ERROR"
}

Log ""
Log "========================================="
Log "=== COMPLETE INSTALLATION FINISHED ==="
Log "========================================="
Log "Log File: C:\temp\complete_install.log"
Log ""

# Display final summary in console
Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "INSTALLATION COMPLETE" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Installation Phases Completed:" -ForegroundColor Yellow
Write-Host "  Phase 1: Download RAR from FTP" -ForegroundColor White
Write-Host "  Phase 2: Extract to C:\" -ForegroundColor White
Write-Host "  Phase 3: SQL Server 2014 Express" -ForegroundColor White
Write-Host "  Phase 4: SQL Server Management Studio" -ForegroundColor White
Write-Host "  Phase 5: SAP Crystal Reports Runtime" -ForegroundColor White
Write-Host "  Phase 6: Database Restore" -ForegroundColor White
Write-Host "  Phase 7: Application Shortcuts & Launch" -ForegroundColor White
Write-Host ""
Write-Host "Check the log file for details:" -ForegroundColor Yellow
Write-Host "C:\temp\complete_install.log" -ForegroundColor White
Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")