<#
.Example: $($myInvocation.myCommand.name) | Set-WindowTitle
#>

function Set-WindowTitle {
[CmdletBinding()]
    PARAM(
        
        # defaults to $($myInvocation.myCommand.name)
        [Parameter(Mandatory=$true, 
                   ValueFromPipeline=$true,
                   Position=0)]
        [string]$Title
    )

    $Host.UI.RawUI.WindowTitle = $Title
}