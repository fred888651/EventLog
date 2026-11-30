# Compress cliXML files older than $hours hours
	function Compress-Data {

				[CmdletBinding(
					SupportsShouldProcess = $true,
					ConfirmImpact = 'Low'
				)]

				PARAM(

					# Input Dir
					[Parameter(Mandatory=$true)]
					$FolderFullName = $dataDir ,

					# Hours
					[Parameter(Mandatory=$false)]
					[uint32]$Hours = $Hours ,
					
					[Parameter(Mandatory=$false)]
					[string]$Filter = '*.cliXML'

				)

				$files = Get-ChildItem -Path $FolderFullName -Filter $filter | Where-Object { $_.CreationTime -le (Get-Date).AddHours(-$Hours) }
				
				if ($null -eq $files) {

					Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) No files to compress."
					return

				}
				
				write-debug "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Files to be compressed:"
				$files | foreach-object -process{ write-debug $_.fullname }
						

				$zipFile = Join-Path $ZipDir "$Start3.zip"

				if (-not $PSCmdlet.ShouldProcess($zipFile, 'Create ZIP archive')) {
					return
				}

				Add-Type -AssemblyName System.IO.Compression.FileSystem

				$zip = [System.IO.Compression.ZipFile]::Open(
					$zipFile,
					[System.IO.Compression.ZipArchiveMode]::Create
				)

				try {

					foreach ($file in $files) {

						if ($PSCmdlet.ShouldProcess(
							$file.FullName,
							"Add file to archive '$zipFile'"
						)) {

							[System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
								$zip,
								$file.FullName,
								$file.Name,
								[System.IO.Compression.CompressionLevel]::Optimal
							) | Out-Null
						}
					}

					Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Archive file name '$zipFile'."
				}
				catch {
					Write-Error $_
				}
				finally {
					$zip.Dispose()
				}

				if ($null -ne $files) {
					$files.Clear()
				}
		}