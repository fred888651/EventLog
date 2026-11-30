# Remove compressed files, older than $factor x $hours hours .
	function Delete-OldArchive {

					[CmdletBinding(
						SupportsShouldProcess = $true,
						ConfirmImpact = 'Medium'
					)]

					PARAM(

						[Parameter(Mandatory=$true)]
						[string]$DataDir = $DataDir + "Archive" ,

						[Parameter(Mandatory=$true)]
						[uint32]$Hours = $Hours ,
						
						[Parameter(Mandatory=$false)]
						[ValidateRange(2,6)]
						[uint32]$Factor = 2 ,
						
						[Parameter(Mandatory=$false)]
						[string]$Filter = '*.zip'
					
					)

					try {

						$CutoffDate = (Get-Date).AddHours((-1) * $Factor * $Hours)
						
						$files = Get-ChildItem -Path $DataDir -Filter $filter -ErrorAction Stop | Where-Object {$_.CreationTime -le $CutoffDate} 
						
						if ($null -eq $files) {

							Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) No files to compress."
							return

						}
						
						write-debug "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Files to be deleted:"
						$files | foreach-object -process{ write-debug $_.fullname }
						
						$files | ForEach-Object {

								if ( $PSCmdlet.ShouldProcess( $_.FullName,"Delete archive older than $($Factor * $Hours) hours") ) 
								{

									Remove-Item -Path $_.FullName -Force -Confirm:$false -ErrorAction Stop
								
								}
								
							}
					}
					catch {
						
						Write-Error $_
					
					}
					finally{
						
						if ( !($null -eq $files) ){
							$files.Clear()
						}
						
					}
		}