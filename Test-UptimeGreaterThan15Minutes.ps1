Function Test-UptimeGreaterThan15Minutes {
    [CmdletBinding()]
    [OutputType([boolean])]
    PARAM()
	
	$uptimeSeconds = ( (Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).totalSeconds
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Uptime '$($uptimeSeconds)' [sec] ."
    RETURN ( ( (Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).totalSeconds -ge (15 * 60))

}