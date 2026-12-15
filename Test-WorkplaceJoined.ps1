function Test-WorkplaceJoined {

    [CmdletBinding()]
    param()
	
	$exePath = "$env:WINDIR\System32\dsregcmd.exe"
	
	if( ($null -eq $exePath) -OR !(Test-Path $exePath -PathType Leaf ) )
	{ 

		Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) command '$($exepath)' not found ."
		RETURN

	}
	
    try {
        
        $status = dsregcmd /status 2>$null | Out-String

        #Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)"
        #$status | ForEach-Object -Process{ write-debug "$($_)" }

        $result = ($status -match 'WorkplaceJoined\s*:\s*YES')
        
        if($true -eq $result){

            Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is workplace joined ."
            RETURN $true 

        }

        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is not workplace joined ."
        RETURN $false 


    }
    catch {
        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to determine workplace join status: $($_.Exception.Message)"
        return $false
    }
}