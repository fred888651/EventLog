$homeDir = "$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel"
Set-Location $homeDir 

        Function Get-DateTimeFQDN{ 
        
            RETURN [string]"$((Get-Date).ToString("o")) $([System.Net.Dns]::GetHostByName($env:COMPUTERNAME).hostname)"; 
        
        }
		
		Function Test-IsAdministrator {
			$currentIdentity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
			$principal = [System.Security.Principal.WindowsPrincipal]::new($currentIdentity)

			return $principal.IsInRole(
				[System.Security.Principal.WindowsBuiltInRole]::Administrator
			)
		}
		
		# Require admin
		If( !(Test-IsAdministrator) )
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Administrative privileges required ."
			RETURN

		}

		# Require powershell 7.x
		if( $PSVersionTable.PSVersion.major -lt '7')
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Powershell version 7.x required ."
			RETURN

		}
		
		# Require computername to begin with NN
		# Very useful in some larger orgs, with a structured naming standard...

		Function Test-ComputerName { PARAM([string]$computerNameStartWith) ; RETURN $env:COMPUTERNAME -NOTLIKE "$($computerNameStartWith)*" }

			If(

				!(

					[string]::IsNullOrEmpty($computerNameStartWith) -OR
					[string]::IsNullOrWhiteSpace($computerNameStartWith)

				) -AND
				!(

					Test-ComputerName -computerNameStartWith $computerNameStartWith

				)

		)
		{

			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Computername $env:COMPUTERNAME does not begin with '$($computerNameStartWith)' ."
			RETURN

		}

		
		Function Test-CpuLoadIsHigh{
			
			[CmdletBinding()]
			
			PARAM(
				
				[Parameter(Mandatory=$false)]
				[ValidateRange(50,99)]
				[double]$maxCpuLoad = '60' ,
				
				[Parameter(Mandatory=$false)]
				[ValidateRange(1,7)]
				[uint16]$samples = '3'
			
			)
			
			[system.collections.arraylist]$cpuLoad = @()
			
				For($i=1 ; $i -le $samples ; $i++){	
				
					$cpuLoad += (get-ciminstance win32_processor).loadpercentage
					[uint32]$ms = (get-random -min 0 -max 500)
					start-sleep -milliSeconds $ms 
					
				}

					if( ($cpuLoad | measure-object -average).average -ge $maxCpuLoad ){

						RETURN $TRUE

					}
					else{

						RETURN $FALSE

					}
		}

		if(Test-CpuLoadIsHigh)
		{

			write-warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) High Cpu Load ."

		}


. .\Get-WinEventLogParallel.ps1
$verbosePreference = "CONTINUE"
$debugPreference = "CONTINUE"
Get-WinEventLogParallel -verbose -debug