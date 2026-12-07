Vaidya — Flutter App
What's built so far
`lib/theme/app_theme.dart` — all colors, text styles, and the shared input decoration (Medix-style teal palette)
`lib/widgets/primary_button.dart` — reusable teal rounded button
`lib/screens/splash_screen.dart` — logo splash, auto-navigates to Login after 2s
`lib/screens/login_screen.dart` — full login form with validation (email + password)
`lib/screens/signup_screen.dart` — placeholder, built fully in the next step
How to run this on your machine
Install Flutter SDK: https://docs.flutter.dev/get-started/install
Open this folder in VS Code or Android Studio
In terminal, inside this folder, run:
```
   flutter pub get
   flutter run
   ```
Pick an emulator or connected phone when prompted.
Notes
Login currently shows a "not connected to backend" message on submit — this is intentional. We'll wire it to Firebase Auth (or your chosen backend) once the UI flow is complete.
Font used is Poppins via `google_fonts` package (already added to pubspec.yaml) — matches the rounded, friendly look of the Medix reference.
Next screens to build: Signup, OTP verification, Home dashboard, Doctor list, AI chatbot.