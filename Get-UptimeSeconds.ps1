Function Get-UptimeSeconds {
    [CmdletBinding()]
    [OutputType([double])]
    PARAM()
	
	$uptimeSeconds = ( (Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).totalSeconds
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime '$($uptimeSeconds)' [sec] ."
    RETURN [double]( ( (Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).totalSeconds )

}