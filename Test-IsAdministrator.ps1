function Test-IsAdministrator{
    [CmdletBinding()]
    [OutputType([boolean])]
    param()

    try {
        
        $CurrentIdentity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
        $Principal = [System.Security.Principal.WindowsPrincipal]::new($CurrentIdentity)

        RETURN $Principal.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
    
    }
    catch {
        
		Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $_"
        
    }
}