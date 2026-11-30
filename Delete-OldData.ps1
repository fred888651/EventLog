# Delete .cliXML files that just got compressed .
	Function Delete-OldData {

					[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
					PARAM(

						[Parameter(Mandatory=$true)]
						[string]$dataDir = $dataDir ,

						[Parameter(Mandatory=$true)]
						[uint16]$Hours ,
						
						[Parameter(Mandatory=$false)]
						[string]$Filter = '*.cliXML'

					)
					
					
					$files = Get-ChildItem -Path $DataDir -Filter $filter -ErrorAction Stop | Where-Object { $_.CreationTime -le (Get-Date).AddHours(-$Hours) }
					
					if ($null -eq $files) {

						Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) No files to compress."
						return

					}
					
					write-debug "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Files to be deleted:"
					$files | foreach-object -process{ write-debug $_.fullname }
						
					
					try {
						
						$files | ForEach-Object -process {

								if ($PSCmdlet.ShouldProcess($_.FullName, 'Delete file'))
								{
									
									Remove-Item -Path $_.FullName -Force -Confirm:$false -ErrorAction Stop
								
								}
								
							}#Foreach
							
							 
					}
					catch {
						
						Write-Error $_
					
					}
					finally{
					
						if ( !($null -eq $files) ) {

							$files.clear() 

						}					
						
					}
	}