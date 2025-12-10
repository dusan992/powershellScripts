# Definišite putanju do foldera sa CRL fajlovima
$crlFolderPath = ""

# Definišite email parametre
$smtpServer = ""
$from = ""
$to = ""
#$SmtpPort = 587
$subject = "CRL warning"
$hostname = $env:COMPUTERNAME  # Dobijanje imena servera

# Funkcija za slanje emaila
function Send-AlertEmail {
    param (
        [string]$body
    )
    Send-MailMessage -SmtpServer $smtpServer -From $from -To $to -Subject $subject -Body $body #-Port $SmtpPort
}

# Funkcija za proveru isteka CRL-a
function Check-CrlExpiration {
    param (
        [string]$crlFilePath
    )

    $crlInfo = certutil -dump $crlFilePath
    $expirationLine = $crlInfo | Select-String "nextUpdate"

    if ($expirationLine) {
        # Izdvojite datum isteka
        $expirationDate = $expirationLine -replace ".*: ", ""
        return [datetime]::Parse($expirationDate)
    } else {
        Write-Host "Nije moguće pronaći datum isteka u CRL-u '$crlFilePath'."
        return $null
    }
}

# Funkcija za procesiranje CRL fajlova
function Process-CrlFiles {
    param (
        [string]$crlFolderPath
    )

    $crlFiles = Get-ChildItem -Path $crlFolderPath -Filter *.crl

    foreach ($crlFile in $crlFiles) {
        $crlFilePath = $crlFile.FullName

        if (Test-Path $crlFilePath) {
            $expirationDateTime = Check-CrlExpiration -crlFilePath $crlFilePath

            if ($expirationDateTime) {
                if ($expirationDateTime -le (Get-Date).AddHours(0)) {
                    Send-AlertEmail -body "CRL lista '$crlFilePath' na serveru $hostname je istekla."
                    Write-Host "Upozorenje: CRL lista '$crlFilePath' na serveru $hostname je istekla. Email je poslat."
                }
                elseif ($expirationDateTime -le (Get-Date).AddHours(1)) {
                    Send-AlertEmail -body "CRL lista '$crlFilePath' na serveru $hostname važi još manje od 1 sata."
                    Write-Host "Upozorenje: CRL lista '$crlFilePath' na serveru $hostname važi još manje od 1 sata. Email je poslat."
                }
                elseif ($expirationDateTime -le (Get-Date).AddHours(2)) {
                    Send-AlertEmail -body "CRL lista '$crlFilePath' na serveru $hostname važi još manje od 2 sata."
                    Write-Host "Upozorenje: CRL lista '$crlFilePath' na serveru $hostname važi još manje od 2 sata. Email je poslat."
                }
                elseif ($expirationDateTime -le (Get-Date).AddHours(12)) {
                    Send-AlertEmail -body "CRL lista '$crlFilePath' na serveru $hostname važi još manje od 12 sati."
                    Write-Host "Upozorenje: CRL lista '$crlFilePath' na serveru $hostname važi još manje od 12 sati. Email je poslat."
                }
                elseif ($expirationDateTime -le (Get-Date).AddHours(24)) {
                    Send-AlertEmail -body "CRL lista '$crlFilePath' na serveru $hostname važi još manje od 24 sati."
                    Write-Host "Upozorenje: CRL lista '$crlFilePath' na serveru $hostname važi još manje od 24 sati. Email je poslat."
                } else {
                    Write-Host "CRL lista '$crlFilePath' na serveru $hostname važi još više od 24 sati."
                }
            } else {
                Write-Host "Nije moguće pronaći datum isteka u CRL-u '$crlFilePath'."
            }
        } else {
            Write-Host "Navedeni CRL fajl '$crlFilePath' ne postoji."
        }
    }
}

# Pozivanje funkcije za procesiranje CRL fajlova
Process-CrlFiles -crlFolderPath $crlFolderPath
