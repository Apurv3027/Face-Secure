import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'utils/constants.dart';

void main() async {
  // Ensure Flutter engine bindings are fully initialized
  WidgetsFlutterBinding.ensureInitialized();

  bool isFirebaseConfigured = false;
  bool isSupabaseConfigured = false;
  String? initErrorMessage;

  // 1. Initialize Firebase
  // Note: Native Android uses app/google-services.json and iOS uses Runner/GoogleService-Info.plist.
  // Passing no arguments to initializeApp() reads these native config files directly.
  try {
    await Firebase.initializeApp();
    isFirebaseConfigured = true;
  } catch (e) {
    debugPrint("Firebase init failed: $e");
    initErrorMessage = "Firebase initialization failed. Ensure you have added the native config files (google-services.json for Android, GoogleService-Info.plist for iOS).\n\nDetails: $e";
  }

  // 2. Initialize Supabase (with placeholder validation check)
  if (AppConstants.supabaseUrl != 'YOUR_SUPABASE_PROJECT_URL' &&
      AppConstants.supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY') {
    try {
      await Supabase.initialize(
        url: AppConstants.supabaseUrl,
        anonKey: AppConstants.supabaseAnonKey,
      );
      isSupabaseConfigured = true;
    } catch (e) {
      debugPrint("Supabase init failed: $e");
      initErrorMessage = (initErrorMessage ?? "") + "\n\nSupabase initialization failed: $e";
    }
  } else {
    debugPrint("Supabase keys are not configured yet.");
    initErrorMessage = (initErrorMessage ?? "") + "\n\nSupabase keys are currently set to placeholders in 'lib/utils/constants.dart'. Please update them with your project details.";
  }

  // If initialization failed, launch with a configuration helper screen
  if (!isFirebaseConfigured || !isSupabaseConfigured) {
    runApp(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        home: SetupConfigErrorScreen(errorMessage: initErrorMessage ?? "Unknown initialization error."),
      ),
    );
  } else {
    // Both initialized successfully, run the core face secure application
    runApp(const FaceSecureApp());
  }
}

/// A developer-friendly screen displayed when credentials or native configuration files are missing
class SetupConfigErrorScreen extends StatelessWidget {
  final String errorMessage;

  const SetupConfigErrorScreen({super.key, required this.errorMessage});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Configuration Required"),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.settings_suggest, color: Colors.orange, size: 80),
              const SizedBox(height: 24),
              Text(
                "Biometric Services Setup",
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                "To run this application, both Firebase (for face embedding databases) and Supabase (for cropping image buckets) must be configured.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Card(
                color: colorScheme.errorContainer.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: colorScheme.error.withOpacity(0.4)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    errorMessage,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: () {
                  // Simply restarting the app or calling main again if they update files
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Restart the application after configuring credentials")),
                  );
                },
                icon: const Icon(Icons.refresh),
                label: const Text("I have updated the files"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
