function Test-EntraJoined {
    [CmdletBinding()]
    param()
	
	$exePath = (get-command dsregcmd.exe).source
	if( !(Test-Path $exePath -PathType Leaf ) )
	{ 

		Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) command '$($exepath)' not found ."
		RETURN

	}

    try {
        
        $status = dsregcmd /status 2>$null | Out-String
        
        #Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)"
        #$status | ForEach-Object -Process{ write-debug "$($_)" }

        if ($status -match 'AzureAdJoined\s*:\s*YES') {
            
            Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is Entra joined ."
            RETURN $true
        
        }

        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is not Entra joined ."
        RETURN $false
    
    }
    catch {
        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to determine Entra join status: $($_.Exception.Message)"
        return $false
    }
}