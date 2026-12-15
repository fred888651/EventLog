# $errors = @($error) 
# $error | Export-ErrorcliXML
function Export-ErrorcliXML {

    [CmdletBinding()]
    param(
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true
        )]
        [Object]$InputObject,

        [Parameter(Mandatory=$false)]
        [string]$OutFileFullName = (Join-Path $LogDir "Error_$($start2)_$([System.Net.Dns]::GetHostByName($env:COMPUTERNAME).HostName).cliXML")
    )

    begin {

        $results = [System.Collections.Generic.List[object]]::new()

        function Get-ExceptionObject {

            param(
                [System.Exception]
                $Exception
            )

            if ($null -eq $Exception) {
                return $null
            }

            @{
                Type           = $Exception.GetType().FullName
                Message        = $Exception.Message
                HResult        = ('0x{0:X8}' -f $Exception.HResult)
                Source         = $Exception.Source
                StackTrace     = $Exception.StackTrace
                InnerException = Get-ExceptionObject $Exception.InnerException
            }
        }
    }

    process {

        try {

            $result = [ordered]@{

                DateTime = Get-Date -Format o

                FullyQualifiedErrorId =
                    $InputObject.FullyQualifiedErrorId

                ErrorDetails =
                    $InputObject.ErrorDetails?.Message

                Exception =
                    Get-ExceptionObject $InputObject.Exception

                CategoryInfo = @{
                    Category   = [string]$InputObject.CategoryInfo.Category
                    Activity   = [string]$InputObject.CategoryInfo.Activity
                    Reason     = [string]$InputObject.CategoryInfo.Reason
                    TargetName = [string]$InputObject.CategoryInfo.TargetName
                    TargetType = [string]$InputObject.CategoryInfo.TargetType
                }

                InvocationInfo = @{

                    ScriptName =
                        $InputObject.InvocationInfo.ScriptName

                    ScriptLineNumber =
                        $InputObject.InvocationInfo.ScriptLineNumber

                    OffsetInLine =
                        $InputObject.InvocationInfo.OffsetInLine

                    PositionMessage =
                        $InputObject.InvocationInfo.PositionMessage

                    Line =
                        $InputObject.InvocationInfo.Line
                }

                Command = @{

                    Name =
                        $InputObject.InvocationInfo.MyCommand?.Name

                    CommandType =
                        [string]$InputObject.InvocationInfo.MyCommand?.CommandType
                }

                TargetObject = try {
                    $InputObject.TargetObject | Out-String
                }
                catch {
                    $null
                }
            }

            $results.Add($result)

        }
        catch {
			
			Write-Warning "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to serialize an ErrorRecord ."
            
        }
    }

    end {

        try {

            $results | Export-Clixml -Path $outFileFullName -Encoding utf8 -Force -Confirm:$false -EA STOP
			Write-Verbose "Exported $($results.Count) errors to '$OutFileFullName'"
            
		}
        catch {
            
			Write-Error "Failed to export $($results.Count) errors to '$OutFileFullName'"
            Write-Error $_ 
			
        }
    }
}