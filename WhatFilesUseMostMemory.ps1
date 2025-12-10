$folder = "C:\"
$GetDate = (get-date -f yyyy-MM-dd)
Get-ChildItem $folder -recurse -ErrorAction SilentlyContinue |Sort-Object length -descending| Select-Object -first 40 @{Name="MegaBytes";Expression={"{0:F2}" -f ($_.length/1MB)}} , Fullname | Export-Csv -Path "C:\example\ListOfFiles$GetDate.csv"