$TaskName = 'Get-WinEventLogParallel'

$hh = (get-date).Hour
$mm = (get-date).Minute

[uint32]$mm = (Get-Date).Minute

# Massage minutes to 00, 15, 30 or 45 only

If( !($mm % 15 -eq 0) )
{
	# uint32 --> string (sic!)
    If( $mm -ge '0'  -AND $mm -lt '15' ) { [string]$mm = "00"  }
    If( $mm -ge '15' -AND $mm -lt '30' ) { [string]$mm = "15"  }
    If( $mm -ge '30' -AND $mm -lt '45' ) { [string]$mm = "30"  }
    If( $mm -ge '45' -AND $mm -le '59' ) { [string]$mm = "45"  }

}

if($hh.length -eq 1)
{
	
	[string]$hh = "0" + $hh
	
}
else 
{
	
	[string]$hh = $hh
	
}

# Swedish datetime format, this will probably break for en-us locale etc...
# Workaround: New-ScheduledTaskTrigger -Once -At "$($hh):$($mm)" does not work in PS 7.x
# schtasks is simpler then running scheduling from PS 5.1...

[string]$file = "C:\SCRIPTS\Get-WinEventLogParallel\Start.ps1"

& schtasks.exe /Create /TN $TaskName /SC MINUTE /MO 15 /ST "$($hh):$($mm)" /RU SYSTEM /RL HIGHEST /TR "pwsh.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -NonInteractive -NoLogo -File $file" /F
