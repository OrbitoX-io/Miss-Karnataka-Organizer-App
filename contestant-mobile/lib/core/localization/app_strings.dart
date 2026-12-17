import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage { en, kn }

class AppStrings {
  const AppStrings(this.language);
  final AppLanguage language;

  bool get isKannada => language == AppLanguage.kn;

  String get appTitle => 'Miss Karnataka';
  String get tagline => isKannada
      ? 'ಕರ್ನಾಟಕದ ಪರಂಪರೆ, ಗೌರವ ಮತ್ತು ಆತ್ಮವಿಶ್ವಾಸ'
      : 'Heritage, Grace & Crown of Karnataka';

  String get navHome => isKannada ? 'ಮುಖಪುಟ' : 'Home';
  String get navJourney => isKannada ? 'ನನ್ನ ಪಯಣ' : 'My Journey';
  String get navEvents => isKannada ? 'ಕಾರ್ಯಕ್ರಮಗಳು' : 'Events';
  String get navVideos => isKannada ? 'ವೀಡಿಯೊಗಳು' : 'Videos';
  String get navAlerts => isKannada ? 'ಸೂಚನೆಗಳು' : 'Alerts';
  String get navProfile => isKannada ? 'ಪ್ರೊಫೈಲ್' : 'Profile';

  String get continueJourney =>
      isKannada ? 'ಅರ್ಜಿಯನ್ನು ಮುಂದುವರಿಸಿ' : 'Continue Application';
  String get startJourney =>
      isKannada ? 'ನೋಂದಣಿ ಪ್ರಾರಂಭಿಸಿ' : 'Begin Registration';
  String get signIn => isKannada ? 'ಸೈನ್ ಇನ್' : 'Sign In';
}

final appLanguageProvider = StateProvider<AppLanguage>((ref) => AppLanguage.en);

final appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(appLanguageProvider));
});
