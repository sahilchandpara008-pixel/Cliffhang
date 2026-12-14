/// Every key the app needs comes in at build time with
/// `flutter run --dart-define-from-file=env.json` (see env.example.json).
/// Nothing secret lives here: these are all public client keys.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// AdMob ad unit ids. Defaults are Google's public TEST units, safe for development.
  static const admobRewardedId = String.fromEnvironment(
    'ADMOB_REWARDED_ID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const admobInterstitialId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  /// RevenueCat public Google API key (starts with "goog_"). Empty = plans show as "coming soon".
  static const revenueCatKey = String.fromEnvironment('REVENUECAT_GOOGLE_KEY');

  /// RevenueCat entitlement that means "has a plan".
  static const entitlementId = String.fromEnvironment('REVENUECAT_ENTITLEMENT', defaultValue: 'plus');

  /// "play" = Google Play Billing through RevenueCat (the Play Store build).
  /// "upi"  = UPI passes paid in a UPI app (the separate APK build, NOT for the Play Store:
  ///          Google Play's payments policy does not allow other payment methods there).
  static const paymentMode = String.fromEnvironment('PAYMENT_MODE', defaultValue: 'play');
  static bool get upiBuild => paymentMode == 'upi';

  /// Turn on after google-services.json is added (Firebase is the last setup step).
  static const firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');

  /// Show "Save your account" (phone / Google sign-in). Off until phase 8.
  static const accountLinkingEnabled = bool.fromEnvironment('ACCOUNT_LINKING');

  /// Turn on after meta.appId and meta.clientToken are in android/local.properties.
  static const metaEnabled = bool.fromEnvironment('META_ENABLED');

  /// The public website that holds every policy.
  static const websiteUrl = String.fromEnvironment('WEBSITE_URL', defaultValue: 'https://cliffhang-app.vercel.app');
  static String get privacyUrl => '$websiteUrl/privacy';
  static String get termsUrl => '$websiteUrl/terms';
  static String get refundsUrl => '$websiteUrl/refunds';
  static String get coinsRulesUrl => '$websiteUrl/coins-and-passes';
  static String get ratingsUrl => '$websiteUrl/content-ratings';
  static String get deleteAccountUrl => '$websiteUrl/delete-account';
  static const shareBaseUrl = String.fromEnvironment('SHARE_BASE_URL', defaultValue: 'https://play.google.com/store/apps/details?id=com.cliffhang.app');

  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
