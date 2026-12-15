function Test-IntuneEnrolled {
    [CmdletBinding()]
    param()

    try {

        $enrollmentKeys = Get-ChildItem -Path 'HKLM:\SOFTWARE\Microsoft\Enrollments' -ErrorAction Stop

        Foreach($key in $enrollmentKeys) {
            
            $props = Get-ItemProperty -Path $key.PSPath -ErrorAction SilentlyContinue

            if (
                $null -ne $props -and
                $null -ne $props.PSObject.Properties['ProviderID'] -and
                $props.ProviderID -eq 'MS DM Server'
            ) {
                
                Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is Intune enrolled ."
                RETURN $true
            
            }
        
        }

        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Machine is not Intune enrolled ."
        RETURN $false
    
    }
    catch {
        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to determine Intune enrollment: $($_.Exception.Message)"
        RETURN $false
    }
}