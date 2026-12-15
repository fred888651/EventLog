# Read CSV, last $seconds seconds, write CSV with standard deviation for all event types
Function Write-StandardDeviation{

[CmdletBinding()]
PARAM()

Set-Location $homeDir
. .\Get-StandardDeviation.ps1

$inFile = Join-Path $csvDir "welp15m.csv"
$outFile = Join-Path $csvDir "StandardDeviation.csv"

# Base for calc of std dev
[uint32]$Seconds = 3*24*60*60 # 3 days

Try{

    $CsvData = Import-CSV -Path $inFile -Delimiter $CSVDelimiter -Encoding UTF8
    write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Successfully read CSV file: '$($inFile)' ."

}
Catch{

    Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to read CSV file: '$($inFile)' ."
    Write-Error $_
    RETURN

}

Function Set-ValueStandardDeviation{

        Switch($eType){

            {$_ -eq 'SystemError'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                
				$Summary.System.Error.StandardDeviation = $value 
				
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'SystemWarning'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.System.Warning.StandardDeviation = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'SystemInformation'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.System.Information.StandardDeviation = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationError'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.Application.Error.StandardDeviation = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationWarning'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.Application.Warning.StandardDeviation = $value 
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'ApplicationInformation'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.Application.Information.StandardDeviation= $value
                write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) '$($eType)' '$($value)'"

            }

            {$_ -eq 'Security'}
            {

                [double]$value = ($subSet | Get-StandardDeviation)
                $Summary.Security.StandardDeviation = $value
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

            Set-ValueStandardDeviation

            [System.Collections.ArrayList]$subSet=@()
            $eType = $null

    } #Foreach

	# Create CSV file, if missing + build CSV header

	$d = $CsvDelimiter

	If( !(test-path $outFile -pathtype leaf) ){

		[system.collections.arraylist]$CSVHeader = @()

		$CSVHeader += "DateTime"
		$CSVHeader += "$($d)"

		$CSVHeader += "SystemErrorStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "ApplicationErrorStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "SecurityStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "SystemWarningStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "ApplicationWarningStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "SystemInformationStandardDeviation"
		$CSVHeader += "$($d)"

		$CSVHeader += "ApplicationInformationStandardDeviation"

		[String]$CSVHeader = "$CSVHeader".Replace(' ','')

			Try{

				Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Built CSV header: $($CSVHeader) ."

					$CSVHeader | Out-File -FilePath $outFile -Encoding utf8 -Force -Confirm:$false -EA STOP

				Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Created new CSV file, with header: $($outFile) ."

			}
			Catch{

				Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Faied to created new CSV file, with header: $($outFile) ."
				write-error $_

			}

	}

	# Populate CSV data + Append CSV data to file

	[system.collections.arraylist]$CSVData2 = @()

		$CSVdata2 += $Summary.DateTime
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.System.Error.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.Application.Error.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.Security.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.System.Warning.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.Application.Warning.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.System.Information.StandardDeviation
		$CSVData2 += "$($d)"

		$CSVData2 += $Summary.Application.Information.StandardDeviation

		[String]$CSVData2 = "$CSVData2".Replace(' ','')


    Try{

        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($CsvData2) ."

            $CsvData2 | Out-File -FilePath $outFile -Encoding utf8 -Append -Force -Confirm:$false -EA STOP

        Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data appended to $($outFile) ."

    }
    Catch{

        Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Data failed to write $($outFile) ."
        
		$summary | ConvertTo-Json | ForEach-Object -Process{ Write-Debug $_ }
        
		Write-Error $_

    }

@( 'CsvData','CsvData2' ) | foreach-object -process {

	clear-variable $_ -EA silentlyContinue
	remove-variable $_ -EA silentlyContinue

}

} #Function