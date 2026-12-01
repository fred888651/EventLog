# Get-Top Event ID, count and providername (source)
# Append to CSV
Function Get-Top{
[CmdletBinding()]
    PARAM
    (
        
        # Full path to input folder
        [Parameter(Mandatory=$false)]
        [string]$InputFolderFullName = $dataDir ,
        
        # Hours back in time
        [Parameter(Mandatory=$false)]
        [uint32]$Seconds = (24*60*60) ,

        # File type
        [Parameter(Mandatory=$false)]
        [string]$Filter = '*.cliXML' ,

        # Full path to output CSV file 
		[Parameter(Mandatory=$false)]
		[string]$csvFileName = "$($CsvDir)\Top_$($Seconds).CSV" ,

        # CSV delimiter
        [Parameter(Mandatory=$false)]
        [string]$CsvDelimiter = ","
    
    )

# Storage
[PSCustomObject]$topObj = @{

        'Top' = @{
    
        'System'      = @{
            
            'Error' = @{
                
                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }

            'Warning' = @{
            
                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }

            'Information' = @{

                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }        
        
        }

        'Application' = @{
            
            'Error' = @{
                
                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }

            'Warning' = @{
            
                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }

            'Information' = @{

                Id = "Null"
                Count = "Null"
                ProviderName = "Null"
            
            }        
        
        }
    
        'Security'    = @{
            
                Id = "Null"
                Count = "Null"
                
          }

    }

}

Function Get-TopID{
    
	[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1
		
	)
    
	if($r.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}

    RETURN [string]($r | Group-Object -Property Id | Sort-Object count -Descending | Select-Object -First $first).Name

}

Function Get-TopCount{
    
	[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1
		
	)
	
    if($r.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}

    RETURN [string]($r | Group-Object -Property Id | Sort-Object count -Descending | Select-Object -First $first).Count

}

Function Get-TopProviderName{

[CmdletBinding()]
	PARAM(  
	
		[Parameter(Mandatory=$false)]
		[ValidateRange(1,3)]
		[uint16]$First = 1,
		
		[Parameter(Mandatory=$true)]
		[string]$Id # = (Get-TopId)

	)

if($r.count -eq 0){ 
	
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) No event/s found in '$($type)' ."
		RETURN "NULL" 
	
	}


RETURN [string]($r | Where-Object{ $_.id -eq $id } | Group-Object -Property ProviderName | select-object -first $first).Name

}

Function Set-Top{
	
    [CmdletBinding()]
    
	PARAM(

    [Parameter(Mandatory=$false)]
    [ValidateSet("SystemError", "ApplicationError", "Security")]
    [string]$Type
    
    )
    
    Switch($Type){

            {$_ -eq 'SystemError'}
            {
            
                $topObj.Top.System.Error.Count = (Get-TopCount)
                
                $id = (Get-TopId)
                $topObj.Top.System.Error.Id = $id 

                $topObj.Top.System.Error.ProviderName = (Get-TopProviderName -Id $id) 

                Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($topObj.Top.System.Error.Count) Id: $($topObj.Top.System.Error.Id) ProviderName: $($topObj.Top.System.Error.ProviderName) ."

                BREAK

            }

            {$_ -eq 'ApplicationError'}
            {
            
                $topObj.Top.Application.Error.Count = (Get-TopCount)
                
                $id = (Get-TopId)
                $topObj.Top.Application.Error.Id = $id 

                $topObj.Top.Application.Error.ProviderName = (Get-TopProviderName -Id $id) 

                Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($topObj.Top.Application.Error.Count) Id: $($topObj.Top.Application.Error.Id) ProviderName: $($topObj.Top.Application.Error.ProviderName) ."

                BREAK

            }
            
            {$_ -eq 'Security'}
            {
            
                $topObj.Top.Security.Count = (Get-TopCount)
                $topObj.Top.Security.Id = (Get-TopID) 
                
                Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type) Count: $($topObj.Top.Security.Count) Id: $($topObj.Top.Security.Id) ."

                BREAK

            } 
        } # Switch

}

@(

'Security',
'SystemError',
'ApplicationError'

) | ForEach-Object -Process{

    Try{

        $type = $null
        $type = $_

        #Workaround: 'Cannot overwrite variable r because the variable has been optimized.'
        @( 'r' ) | ForEach-Object -Process{ Clear-Variable $_ -EA SilentlyContinue ; Remove-Variable $_ -EA SilentlyContinue } 
        New-Variable -name r -Value ( [System.Collections.Arraylist]::new() ) 

        Get-ChildItem $InputFolderFullName -File -Filter $filter -EA STOP | Select-Object FullName,Name,Length,CreationTime | Where-Object{
    
            $_.name -MATCH $type -AND 
            $_.creationTime -ge (Get-Date).AddSeconds(-$seconds) -AND 
            $_.length -gt 82
        
        } | Sort-Object creationTime | foreach-object -Process{
            
            Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type): $($($_ | Select-Object length,creationTime,Fullname | ConvertTo-Json))"
            
                $r += import-cliXML -Path $_.fullname -EA STOP
            
            Write-Debug "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($type): $($r.count) event/s stored ." 
            
        }# Foreach 

    }
    Catch{
    
        Write-Error $_
    
    }

    Set-Top -Type $type -verbose 
    
}# Foreach 

Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($($($topObj | ConvertTo-Json)))"

@( 'r' ) | ForEach-Object -Process{ Clear-Variable $_ -EA SilentlyContinue ; Remove-Variable $_ -EA SilentlyContinue } 

[string]$d = $CsvDelimiter

if( !(Test-Path $csvFileName -PathType Leaf) )
{

    [System.Collections.ArrayList]$csvHeader = @( "DateTime" ) 

    $csvHeader += "$($d)"
    $csvHeader += "SystemErrorTopId$($d)SystemErrorTopCount$($d)SystemErrorTopProviderName"
    $csvHeader += "$($d)"
    $csvHeader += "ApplicationErrorTopId$($d)ApplicationErrorTopCount$($d)ApplicationErrorTopProviderName"
    $csvHeader += "$($d)"
    $csvHeader += "SecurityTopId$($d)SecurityTopId$($d)SecurityTopCount"

    [string]$csvHeader = "$csvHeader".Replace(' ','')    

    Try{
    
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created CSV file and wrote header: $($CsvHeader) --> $($CsvFileName) ."
        $CsvHeader | Out-File $csvFileName -Encoding utf8 -Force -Confirm:$false
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created new CSV file $($CsvFileName) ."
    
    }
    Catch{

        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to create CSV file with header: $($CsvHeader) --> $($CsvFileName) ."
        Write-Error $_

    }

}

[System.Collections.ArrayList]$CsvData = @( $start2 ) 
$CsvData += "$($d)"
$CsvData += "$($topObj.Top.System.Error.Id)$($d)$($topObj.Top.System.Error.Count)$($d)$($topObj.Top.System.Error.ProviderName)"
$CsvData += "$($d)"
$CsvData += "$($topObj.Top.Application.Error.Id)$($d)$($topObj.Top.Application.Error.Count)$($d)$($topObj.Top.Application.Error.ProviderName)"
$CsvData += "$($d)"
$CsvData += "$($topObj.Top.Security.Id)$($d)$($topObj.Top.Security.Count)"

[string]$CsvData = "$CsvData".Replace(' ','')  

Try{

    
    Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($CsvData) ."
    $CsvData | out-file $csvFileName -Encoding utf8 -Append -Force -Confirm:$false -EA STOP
    Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Added data: $($CsvData) --> $($CsvFileName) ."
    
}
Catch{
    
    Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to add data: $($CsvData) --> $($CsvFileName) ."
    Write-Error $_

}

$topObj    = $null
$CsvHeader = ""
$CsvData   = ""

} # Get-Top 