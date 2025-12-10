# ============================================
# SETTINGS
# ============================================

# Space threshold (GB)
$thresholdGB = 20

# Error log path
$errorLogPath = "C:\example\ErrorLog.txt"

# CSV report path
$csvReportPath = "C:\example\largest_files_report.csv"

# Excluded directories
$excludeDirs = @(
    "C:\Windows",
    "C:\Program Files",
    "C:\Program Files (x86)",
    "C:\ProgramData"
)

# SMTP settings
$smtpServer = ""
$smtpPort = 587
$smtpUsername = ""
$smtpPassword = ""

# Multiple email recipients
$emailTo = @(
    "user1@example.com",
    "user2@example.com",
    "user3@example.com"
)


# ============================================
# ENSURE DIRECTORIES EXIST
# ============================================

# Log directory
$logFolder = Split-Path $errorLogPath

if (!(Test-Path $logFolder)) {
    try {
        New-Item -ItemType Directory -Path $logFolder -Force | Out-Null
        Write-Host "Created log folder: $logFolder"
    }
    catch {
        Write-Host "Failed to create log folder: $logFolder"
        exit
    }
}

# CSV directory
$csvFolder = Split-Path $csvReportPath
if (!(Test-Path $csvFolder)) {
    try {
        New-Item -ItemType Directory -Path $csvFolder -Force | Out-Null
    }
    catch {
        Write-Host "Failed to create CSV report folder: $csvFolder"
        exit
    }
}


# ============================================
# MAIN LOGIC
# ============================================

try {
    # --------------------------------------------
    # Get free space
    # --------------------------------------------
    $drive = Get-PSDrive -Name C -ErrorAction Stop
    $freeSpaceGB = [math]::Round($drive.Free / 1GB, 2)


    # --------------------------------------------
    # Find largest files (excluding dirs)
    # --------------------------------------------
    $largestFiles = Get-ChildItem -Path "C:\" -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $excludeDirs -notcontains $_.DirectoryName } |
        Sort-Object Length -Descending |
        Select-Object -First 20 |
        Select-Object @{Name="FullName";Expression={$_.FullName}},
                      @{Name="SizeGB";Expression={[math]::Round($_.Length/1GB, 3)}},
                      LastWriteTime


    # --------------------------------------------
    # Save CSV report
    # --------------------------------------------
    try {
        $largestFiles | Export-Csv -Path $csvReportPath -NoTypeInformation -Encoding UTF8
        Write-Host "CSV report saved to: $csvReportPath"
    }
    catch {
        Write-Host "Failed to save CSV report."
        throw $_
    }


    # ============================================
    # CHECK THRESHOLD
    # ============================================
    if ($freeSpaceGB -lt $thresholdGB) {

        Write-Host "Free space low ($freeSpaceGB GB). Preparing email..."

        # --------------------------------------------
        # Validate SMTP settings
        # --------------------------------------------
        if (-not $smtpServer -or -not $smtpUsername -or -not $smtpPassword -or $emailTo.Count -eq 0) {
            Write-Host "ERROR: SMTP fields not populated — email NOT sent."
            throw "SMTP settings incomplete."
        }

        # --------------------------------------------
        # Check SMTP connectivity
        # --------------------------------------------
        $smtpCheck = Test-NetConnection -ComputerName $smtpServer -Port $smtpPort

        if (-not $smtpCheck.TcpTestSucceeded) {
            Write-Host "ERROR: Cannot reach SMTP server: $smtpServer:$smtpPort"
            throw "SMTP server unreachable."
        }

        # --------------------------------------------
        # Email content
        # --------------------------------------------
        $emailSubject = "C: Drive Low Space Warning"
        $emailBody = "C: drive low on space. Free: $freeSpaceGB GB`r`n`r`n"
        $emailBody += "CSV report of the largest files is attached.`r`n"


        # --------------------------------------------
        # Send email with CSV attachment
        # --------------------------------------------
        Send-MailMessage -SmtpServer $smtpServer -Port $smtpPort -UseSsl `
            -From $smtpUsername -To $emailTo -Subject $emailSubject -Body $emailBody `
            -Attachments $csvReportPath `
            -Credential (New-Object System.Management.Automation.PSCredential(
                $smtpUsername,
                (ConvertTo-SecureString $smtpPassword -AsPlainText -Force)
            ))

        Write-Host "Email sent with CSV attachment."
    }
    else {
        Write-Host "Disk OK ($freeSpaceGB GB free). CSV saved, email not sent."
    }

} catch {
    # ============================================
    # ERROR HANDLING
    # ============================================

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $msg = "[$timestamp] ERROR: $($_.Exception.Message)"

    $msg | Out-File -FilePath $errorLogPath -Append
    Write-Host "An error occurred. Logged to $errorLogPath"
}
