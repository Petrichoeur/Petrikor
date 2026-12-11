# PETRIKOR — Guide d'export Android

La branche `android` adapte l'interface, les contrôles tactiles, la zone de sécurité (encoche / gestes) et le cycle de vie Android pour jouer confortablement sur smartphone.

## Prérequis sur la machine de build

Les templates Godot `4.7.2.stable` (`android_debug.apk` / `android_release.apk`) sont déjà présents dans `~/.local/share/godot/export_templates/4.7.2.stable/`.
Pour assembler et signer un `.apk` (ou `.aab`), installez :

1. **OpenJDK 17** (`java`, `keytool`)
2. **Android SDK** (Platform-Tools + Build-Tools + Platform Android 35, `apksigner` / `adb`)
3. **Keystore de debug** (pour les builds de test) :
   ```bash
   keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
     -keystore ~/.android/debug.keystore -storepass android \
     -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
   ```

Dans Godot (`Editor > Editor Settings > Export > Android`), renseignez :
- **Java SDK Path** (ex. `/usr/lib/jvm/java-17-openjdk-amd64`)
- **Android SDK Path** (ex. `~/Android/Sdk`)

## Exporter l'APK

```bash
mkdir -p export/android
godot --headless --path . --export-debug "Android" export/android/petrikor-debug.apk
```

Pour installer directement sur un téléphone branché en USB (débogage USB activé) :

```bash
adb install -r export/android/petrikor-debug.apk
```
