Function Set-PSScriptBlockLogging{

[CmdletBinding()]
    PARAM
    (
        [Parameter(Mandatory=$false,ValueFromPipeline=$true)]
        [boolean]$Enable = $false
    )

$Path = 'Registry::HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging'

if($Enable){

	$value = 1

}
else
{

	$value = 0

}

	Try{

		if( !(test-path $path) ){
			
			New-Item -Path $Path -Force -confirm:$false -EA STOP | Out-Null
			Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created new registry key $($path) ."
		
		}
		
		New-ItemProperty -Path $Path -Name EnableScriptBlockLogging -PropertyType DWord -Value $value -Force -confirm:$false -EA STOP | out-null
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Value successfully set to $($path) == $($value) ."

	}
	Catch{

		Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to set value $($path) == $($value) ."
		Write-error $_ 

	}

}