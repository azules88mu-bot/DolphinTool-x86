@echo off
setlocal
cd /d "%~dp0"
if not exist "RVZSharp.exe" (
  echo No se encuentra RVZSharp.exe. Extrae el ZIP completo.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -STA -Command ^
 "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.OpenFileDialog; $d.Title='Selecciona una imagen ISO de GameCube o Wii'; $d.Filter='Imagen ISO (*.iso)|*.iso|Todos los archivos (*.*)|*.*'; if($d.ShowDialog() -eq 'OK'){ $in=$d.FileName; $out=[System.IO.Path]::ChangeExtension($in,'.rvz'); & (Join-Path (Get-Location) 'RVZSharp.exe') convert -i $in -o $out -f rvz -c zstd -l 5 -b 131072; if($LASTEXITCODE -eq 0){[System.Windows.Forms.MessageBox]::Show('Conversión terminada: '+$out,'RVZSharp')} else {[System.Windows.Forms.MessageBox]::Show('La conversión ha fallado. Consulta la ventana de consola.','RVZSharp','OK','Error')} }"
echo.
pause
