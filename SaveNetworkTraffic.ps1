# Definiši izlazni CSV fajl
$serverName = $env:COMPUTERNAME
$outputFile = "C:\example\${serverName}_NetworkTraffic1.csv"

# Proveri da li fajl postoji, ako ne, kreiraj ga sa zaglavljem
if (-not (Test-Path $outputFile)) {
    "ServerName,LocalAddress,LocalPort,RemoteAddress,RemoteFQDN,RemotePort,State" | Out-File -FilePath $outputFile
}

# Funkcija za proveru da li je IP adresa već snimljena u CSV fajlu
function Is-IpAddressAlreadyLogged {
    param (
        [string]$remoteAddress
    )

    # Pročitaj sve linije iz fajla i proveri da li IP adresa već postoji
    $existingEntries = Get-Content $outputFile
    foreach ($line in $existingEntries) {
        if ($line -match ",$remoteAddress,") {
            return $true
        }
    }

    return $false
}

# Postavi trajanje snimanja na X minuta (u sekundama)
$durationInSeconds = 86400
$endTime = (Get-Date).AddSeconds($durationInSeconds)

# Praćenje mrežnih veza dok traje vremenski period od X minuta
while ((Get-Date) -lt $endTime) {
    # Dobij sve aktuelne TCP konekcije
    $connections = Get-NetTCPConnection | Where-Object { $_.State -eq 'Established' -and $_.LocalAddress -ne '0.0.0.0' }

    foreach ($connection in $connections) {
        # Proveri da li je veza odlazna (LocalAddress je lokalna mašina, RemoteAddress je udaljena)
        if ($connection.LocalAddress -ne '0.0.0.0' -and $connection.RemoteAddress) {
            # Pokušaj da rešiš FQDN udaljenog računara
            try {
                $remoteFQDN = (Resolve-DnsName -Name $connection.RemoteAddress -ErrorAction SilentlyContinue).NameHost
            } catch {
                $remoteFQDN = "N/A"
            }

            # Proveri da li je destinacija već snimljena u CSV fajlu
            if (-not (Is-IpAddressAlreadyLogged -remoteAddress $connection.RemoteAddress)) {
                # Snimanje podataka u CSV format
                $outputLine = "$serverName,$($connection.LocalAddress),$($connection.LocalPort),$($connection.RemoteAddress),$remoteFQDN,$($connection.RemotePort),$($connection.State)"
                $outputLine | Out-File -FilePath $outputFile -Append
            }
        }
    }

    # Pauza od 5 sekundi pre sledećeg snimanja
    Start-Sleep -Seconds 5
}

Write-Host "Snimanje završeno nakon 20 minuta."
