# VoiceType

**Aplicación de dictado por voz para macOS** que transcribe tu voz y pega el texto automáticamente donde esté el cursor.

## Descripción

VoiceType es una aplicación de barra de menú para macOS que permite dictar texto usando tu voz. Utiliza **whisper.cpp** para transcripción local (sin enviar datos a la nube), garantizando privacidad total.

### Características

- **Transcripción 100% local** - Usa whisper.cpp, no requiere internet
- **Auto-paste** - El texto transcrito se pega automáticamente donde está el cursor
- **Atajo global** - Cmd+Shift+R para iniciar/detener grabación desde cualquier app
- **Visualización de ondas** - Muestra el nivel de audio en tiempo real mientras grabas
- **Widget flotante** - Interfaz minimalista y elegante
- **Modelo medium** - Alta precisión de transcripción (~1.4GB)
- **Soporte multiidioma** - Español por defecto, configurable

## Requisitos del Sistema

- macOS 13.0 (Ventura) o superior
- Apple Silicon (M1/M2/M3) o Intel

## Instalación

1. Descarga la última versión desde Releases
2. Arrastra `VoiceType.app` a la carpeta Aplicaciones
3. Abre la app y concede los permisos necesarios:
   - **Micrófono** - Para grabar tu voz
   - **Accesibilidad** - Para pegar texto automáticamente

## Uso

1. **Iniciar grabación**: Presiona `Cmd+Shift+R` o haz clic en el ícono de la barra de menú
2. **Habla** - Verás las ondas moverse mientras hablas
3. **Detener grabación**: Presiona `Cmd+Shift+R` de nuevo
4. **Espera** - La transcripción toma 2-5 segundos
5. **Listo** - El texto se pega automáticamente donde estaba tu cursor

## Estructura del Proyecto

```
VoiceType/
├── VoiceTypeApp.swift           # Entry point con MenuBarExtra
├── Info.plist                   # Configuración y permisos
├── VoiceType.entitlements       # Entitlements (sin sandbox)
│
├── Models/
│   └── AppState.swift           # Estado global de la aplicación
│
├── Services/
│   ├── AudioRecorder.swift      # Grabación de audio (AVAudioEngine)
│   ├── WhisperTranscriber.swift # Transcripción con whisper-cli
│   ├── KeyboardSimulator.swift  # Simulación de Cmd+V
│   └── HotKeyManager.swift      # Atajo global Cmd+Shift+R
│
├── Views/
│   ├── MenuBarView.swift        # Vista del menú
│   └── FloatingWidget.swift     # Widget flotante con waveform
│
└── Resources/
    ├── AppIcon.icns             # Ícono de la aplicación
    ├── whisper-cli              # Binario de whisper.cpp
    ├── ggml-medium.bin          # Modelo de transcripción
    └── lib*.dylib               # Bibliotecas de whisper
```

## Tecnologías

- **SwiftUI** - Interfaz de usuario
- **AVAudioEngine** - Captura de audio a 16kHz mono WAV
- **whisper.cpp** - Motor de transcripción (modelo medium)
- **CGEvent** - Simulación de teclado para auto-paste
- **MenuBarExtra** - Integración con barra de menú de macOS

## Compilación desde Código Fuente

### Requisitos

- Xcode 15+
- macOS 13+

### Pasos

```bash
# Clonar repositorio
git clone https://github.com/tu-usuario/VoiceType.git
cd VoiceType

# Descargar el modelo de whisper (requerido)
curl -L -o VoiceType/Resources/ggml-medium.bin https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-medium.bin

# Abrir en Xcode
open VoiceType.xcodeproj

# Compilar (Release)
xcodebuild -scheme VoiceType -configuration Release

# La app estará en:
# build/Build/Products/Release/VoiceType.app
```

### Descargar Modelo

El modelo `ggml-medium.bin` (~1.4GB) no está incluido en el repositorio. Descárgalo con:

```bash
curl -L -o VoiceType/Resources/ggml-medium.bin https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-medium.bin
```

Modelos alternativos (menos precisos pero más rápidos):
- `ggml-base.bin` (~141MB): https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.bin
- `ggml-small.bin` (~465MB): https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin

### Nota sobre Binarios

El proyecto incluye whisper-cli y sus dependencias pre-compiladas. Si necesitas recompilarlos:

```bash
# Instalar whisper.cpp
brew install whisper-cpp

# Copiar binarios
cp /opt/homebrew/bin/whisper-cli VoiceType/Resources/
cp /opt/homebrew/lib/libwhisper*.dylib VoiceType/Resources/
cp /opt/homebrew/lib/libggml*.dylib VoiceType/Resources/

# Ajustar rutas de bibliotecas
cd VoiceType/Resources
install_name_tool -change @rpath/libwhisper.1.dylib @loader_path/libwhisper.1.dylib whisper-cli
# (repetir para todas las dependencias)
```

## Permisos Requeridos

| Permiso | Descripción |
|---------|-------------|
| Micrófono | Grabar audio para transcripción |
| Accesibilidad | Simular Cmd+V para pegar texto |
| Input Monitoring | Detectar el atajo global Cmd+Shift+R |

## Configuración

La app está configurada para español por defecto. Para cambiar el idioma, modifica el parámetro `language` en `WhisperTranscriber.swift`:

```swift
func transcribe(audioURL: URL, language: String = "es") async throws -> String
```

Idiomas soportados: `en`, `es`, `fr`, `de`, `it`, `pt`, `zh`, `ja`, `ko`, y más.

## Solución de Problemas

### El auto-paste no funciona
1. Ve a Ajustes del Sistema → Privacidad y Seguridad → Accesibilidad
2. Elimina VoiceType de la lista
3. Agrégalo de nuevo y asegúrate de que esté activado

### La transcripción es lenta
El modelo medium ofrece alta precisión pero requiere más tiempo (~3-5 segundos). Para transcripciones más rápidas, puedes usar el modelo base (menos preciso).

### Error "whisper-cli no encontrado"
Asegúrate de que la app esté en /Applications/ y que los binarios estén firmados correctamente.

## Licencia

MIT License

## Créditos

- [whisper.cpp](https://github.com/ggerganov/whisper.cpp) - Motor de transcripción
- [OpenAI Whisper](https://github.com/openai/whisper) - Modelo de IA original
