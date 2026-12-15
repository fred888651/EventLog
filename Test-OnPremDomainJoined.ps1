function Test-OnPremDomainJoined {
    [CmdletBinding()]
    param()

    try {
        
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop

        #Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name)"
        #$cs | ConvertTo-Json | ForEach-Object -Process{ write-debug "$($_)" }

        $result = ($cs.PartOfDomain -and -not [string]::IsNullOrWhiteSpace($cs.Domain))

        if($true -eq $result)
        {
        
            Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is joined to on-prem domain controller ."

        }
        else
        {
        
            Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is not joined to on-prem domain controller ."

        }

        RETURN $result

    }
    catch {
        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to determine domain membership: $($_.Exception.Message)"
        return $false
    }
}