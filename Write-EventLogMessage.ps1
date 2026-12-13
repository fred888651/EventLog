# Works in powershell 7.x + 5.1 - uses .Net methods, (new-eventlog removed from powershell core)
function Write-EventLogMessage {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateSet("Application", "System")]
        [string]$LogName,
		
		# Source == ProviderName
        [Parameter(Mandatory)]
        [string]$ProviderName,

        [Parameter(Mandatory)]
        [string]$Message,

		# Legacy
        [Parameter(Mandatory)]
		#[ValidateRange('0','65534')]
        [uint16]$Id,
		
		# Error = 2 , Warning = 3 , Information = 4
        [Parameter(Mandatory)]
        [ValidateSet('2','3','4')]
        [uint16]$Level
    )

    try {

		Switch($Level){
		
			{$_ -eq '2'}{ Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Level $level == Error ." }
			{$_ -eq '3'}{ Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Level $level == Warning ." }
			{$_ -eq '4'}{ Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Level $level == Information ." }

		}
 
		# Create provider/source if it doesn't exist

        If( ![System.Diagnostics.EventLog]::SourceExists($ProviderName) )
        {
            
            $sourceData = New-Object System.Diagnostics.EventSourceCreationData($ProviderName, $LogName)
            [System.Diagnostics.EventLog]::CreateEventSource($sourceData)

            Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Created new event source '$ProviderName' in log '$LogName'."
        
        } 
        else 
        {
            $existingLog = [System.Diagnostics.EventLog]::LogNameFromSourceName($ProviderName, $env:COMPUTERNAME)
         
            if ($existingLog -ne $LogName)
            {

                Write-Error "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Source '$ProviderName' already exists but is linked to log '$existingLog', not '$LogName'."
                Write-Debug "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Data NOT written: '$Message' to '$ProviderName' in '$LogName' level '$Level' Id '$Id' $_"
                return;
            
            }
        }
                
        # int --> string
        Switch($Level)
        {
            {$_ -eq '4'}{ $LevelString = [System.Diagnostics.EventLogEntryType]::Information ; BREAK;}
            {$_ -eq '3'}{ $LevelString = [System.Diagnostics.EventLogEntryType]::Warning ; BREAK;}
            {$_ -eq '2'}{ $LevelString = [System.Diagnostics.EventLogEntryType]::Error ; BREAK;}
        }

        # Write the event
        
        [System.Diagnostics.EventLog]::WriteEntry($ProviderName, $Message, $levelString , $Id)
        Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Wrote event: '$Message' to '$ProviderName' in '$LogName' level '$Level' Id '$Id' "
    
    }
    catch
    {
        
        Write-Error "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Failed to write event: '$Message' to '$ProviderName' in '$LogName' level '$Level' Id '$Id' $_"
        
    }
}

# Write-EventLogMessage -LogName Application -ProviderName "TEST123456789" -Message (get-date) -Id 999 -Level 2





<#

Function Write-EventLogMessage{
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateSet("Application", "System")]
        [string]$LogName,

        [Parameter(Mandatory)]
        [string]$ProviderName,

        [Parameter(Mandatory)]
        [string]$Message,

        [Parameter(Mandatory)]
        [uint32]$ID,

        [Parameter(Mandatory)]
        [ValidateSet(2, 3, 4)]
        [uint16]$Level

    )
 Begin{ 
 
     if( !(get-command -Name 'New-EventLog' -EA SilentlyContinue) )
     { write-error "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) New-EventLog cmd-let not found. Only Powershell 5.1 supported." ; RETURN } 
 
 }
 Process {
        
        Try{
        
            Write-EventLog -LogName $LogName -Source $ProviderName -EventId $ID -Message $Message -EA STOP;
            Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Event written to LogName $($LogName) ProviderName $($ProviderName) Id $($Id) Level $($Level)"
            
            
        }
        Catch [system.exception]{
            
            # Providername/sourse does not exist, create it and write again
            Try{
                
                #Create providername
                New-EventLog -LogName $LogName -Source $ProviderName -EA STOP
                Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Created new providerName $($ProviderName) in logName $($LogName)"
                
                #Write event
                Write-EventLog -LogName $LogName -Source $ProviderName -EventId $ID -Message $Message -EA STOP;
                Write-Verbose "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Event written to LogName $($LogName) ProviderName $($ProviderName) Id $($Id) Level $($Level)"
                                   
            }
            Catch{
            
                Write-Error "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Unknown exception $_"
              
            }        
            
        }#Catch
        Catch{
        
            Write-Error "$($(Get-DateTimeFQDN)) $($MyInvocation.MyCommand.Name) Unknown exception: $_"
            
        }
    }#Process
}#Function

#>
