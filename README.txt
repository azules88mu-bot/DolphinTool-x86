RVZSharp - conversor ISO a RVZ (Windows x86)

PAQUETE EXPERIMENTAL
Este programa se compila como ejecutable Windows de 32 bits (win-x86), pero utiliza .NET 8.
Microsoft no admite .NET 8 en Windows 7. Por tanto, aunque el EXE sea x86, NO se garantiza que arranque en Windows 7.
Se publica así como primera prueba técnica; no se debe confundir arquitectura de 32 bits con compatibilidad con Windows 7.

Uso:
1. Extrae todo el ZIP en una carpeta.
2. Ejecuta Convertir-a-RVZ.bat.
3. Selecciona la imagen ISO.
4. El programa crea un RVZ junto a la ISO.
5. No cierres la ventana hasta que termine.

También puedes usarlo desde CMD:
RVZSharp.exe convert -i "juego.iso" -o "juego.rvz" -f rvz -c zstd -l 5 -b 131072

Motor de conversión:
RVZSharp, de PureLogicCode, proyecto independiente de código abierto.
https://github.com/purelogiccode/RVZSharp
Licencia del motor: GPL-2.0-or-later. Consulta el archivo LICENSE del proyecto original.

Limitaciones:
- Esta primera compilación solo pretende probar conversión a RVZ desde ISO.
- No se ha podido probar en el Acer del usuario.
- Si Windows 7 muestra un error de sistema o indica que la aplicación no es válida, envía una captura o el texto exacto del error.
