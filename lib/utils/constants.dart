class AppConstants {
  // SUPABASE CONFIGURATION
  // Replace these with your actual Supabase Project API details.
  static const String supabaseUrl = 'https://oagqkpwhjznyrhftvivw.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_1Td3qmsH1TWmbSJFVveaNw_gggkdS-9';

  static const String supabaseProjectName = 'Face Secure';
  static const String supabaseProjectPassword = 'FaceSecure@123';
  
  // STORAGE BUCKET NAME
  static const String supabaseStorageBucket = 'face-images';

  // FACE RECOGNITION CONFIGURATION
  // Euclidean distance threshold. Lower means stricter matching.
  // Standard threshold for MobileFaceNet normalized embeddings is between 0.75 and 1.0.
  // 0.85 is a well-balanced default.
  static const double recognitionThreshold = 0.85;

  // LIVENESS DETECTION CONFIGURATION
  // Eye open probability below this is considered "closed" (blink)
  static const double blinkEyeOpenThreshold = 0.15;
  // Smile probability above this is considered "smiling"
  static const double smileProbabilityThreshold = 0.70;
  
  // Model input dimensions for MobileFaceNet
  static const int modelInputSize = 112;
}
