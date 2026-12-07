Function Get-FQDN{ RETURN [string]"$([System.Net.Dns]::GetHostByName($env:COMPUTERNAME).hostname)";}
Function Get-DateTime{ RETURN [string]"$((Get-Date).ToString("o"))";}
Function Get-DateTimeFQDN{ RETURN [string]"$($(Get-DateTime)) $($(Get-FQDN))";}