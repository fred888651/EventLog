# Read CSV, last $seconds seconds, write CSV with median for all event types
Function Write-Median{

[CmdletBinding()]
PARAM()

Set-Location $homeDir
. .\Get-DateTimeFQDN.ps1  
. .\Get-Median.ps1 

$inFile = Join-Path $csvDir "welp15m.csv"
$outFile = $csvDir + "Median.csv"

$CsvDelimiter = ','
[uint32]$Seconds = 7*24*60*60

Try{

    $CsvData = Import-CSV -Path $inFile -Delimiter $CSVDelimiter -Encoding UTF8
    write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Successfully read CSV file: '$($inFile)' ."

}
Catch{
    
    Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to read CSV file: '$($inFile)' ."
    Write-Error $_
    RETURN

}

$Storage = @{

    'System' = @{
    
        'Error' = @{ Median = '0' }
        'Warning' = @{ Median = '0' }
        'Information' = @{ Median = '0' }

    }

    'Application' = @{
    
        'Error' = @{ Median = '0' }
        'Warning' = @{ Median = '0' }
        'Information' = @{ Median = '0' }

    }

    'Security' = @{
    
        Median = '0' 
    
    }

    'TimeSpan' = @{ Seconds = $Seconds }
    'FQDN' = @{ Seconds = [system.net.dns]::GetHostByName($env:COMPUTERNAME).hostname }
    'DateTime' = @{ DateTime = $start2 }
    
}
Function Set-Value{

        Switch($eType){

            {$_ -eq 'SystemError'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.System.Error.Median = $value
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'SystemWarning'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.System.Warning.Median = $value
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'SystemInformation'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.System.Information.Median = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationError'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.Application.Error.Median = $value
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationWarning'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.Application.Warning.Median = $value
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationInformation'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.Application.Information.Median = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'Security'}
            {  

                [double]$value = ($subSet | Get-Median)
                $Storage.Security.Median = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

        } # Switch
    } # Function Set-Value

    @(

        'SystemError',
        'ApplicationError',
        'Security',
        'SystemWarning',
        'ApplicationWarning',
        'SystemInformation',
        'ApplicationInformation'

    ) | ForEach-Object -Process{

            $eType = $_ 

            [System.Collections.ArrayList]$subSet=@() 

            $subSet=($csvData | Where-Object{ 

                @{ n='DateTimeObject' ; e={ [datetime]::ParseExact( $_.startTime , "yyyy-MM-dd_HHmm" , $null ) -ge (Get-Date).addSeconds(-$Seconds) 

            } } } ) | Select-Object -ExpandProperty $eType 

            Set-Value 

            [System.Collections.ArrayList]$subSet=@() 
            $eType = $null 

    } #Foreach 

    Try{
        
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($($storage | ConvertTo-Json)) ." 
        
            $Storage | ConvertTo-Json | Out-File -FilePath $outFile -Encoding utf8 -Append -Force -Confirm:$false -EA STOP  
        
        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data appended to $($outFile) ." 

    }
    Catch{
        
        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data failed to write $($outFile) ."
        $storage | ConvertTo-Json | ForEach-Object -Process{ Write-Debug $_ }
        Write-Error $_

    }

} #Function