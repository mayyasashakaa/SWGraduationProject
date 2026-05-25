/// Web OAuth client ID from Google Cloud Console (type: Web application).
/// Pass at build time: flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxx.apps.googleusercontent.com
/// Must match backend GOOGLE_CLIENT_ID for ID token verification.
const String kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: '',
);
