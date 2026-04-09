@echo off
echo Fixing Flutter build issue...

echo Step 1: Killing all Dart processes...
taskkill /f /im dart.exe

echo Step 2: Force deleting locked directories...
cmd /c "rmdir /s /q windows\flutter\ephemeral\.plugin_symlinks" 2>nul
cmd /c "rmdir /s /q build" 2>nul
cmd /c "rmdir /s /q .dart_tool" 2>nul

echo Step 3: Running Flutter app on Edge...
flutter run -d edge

echo Done!
