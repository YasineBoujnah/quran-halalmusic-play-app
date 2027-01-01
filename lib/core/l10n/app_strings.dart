import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../services/settings_service.dart';

/// Supported UI languages for Sakinah.
enum AppLanguage {
  en('en', 'English'),
  ar('ar', 'العربية');

  const AppLanguage(this.code, this.label);

  final String code;
  final String label;

  bool get isArabic => this == AppLanguage.ar;

  static AppLanguage fromCode(String? code) =>
      code == 'ar' ? AppLanguage.ar : AppLanguage.en;
}

/// Lightweight localization helper resolving English/Arabic copy and direction.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isArabic => language == AppLanguage.ar;

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String pick(String en, String ar) => isArabic ? ar : en;

  /// Listens to [SettingsService.language], falling back safely to [AppLanguage.en]
  /// if no [SettingsService] provider is mounted above [context].
  static AppStrings of(BuildContext context) {
    try {
      final lang = Provider.of<SettingsService>(context, listen: true).language;
      return AppStrings(lang);
    } on ProviderNotFoundException {
      return const AppStrings(AppLanguage.en);
    } catch (_) {
      return const AppStrings(AppLanguage.en);
    }
  }

  /// Reads [SettingsService.language] without subscribing to updates.
  static AppStrings read(BuildContext context) {
    try {
      final lang =
          Provider.of<SettingsService>(context, listen: false).language;
      return AppStrings(lang);
    } on ProviderNotFoundException {
      return const AppStrings(AppLanguage.en);
    } catch (_) {
      return const AppStrings(AppLanguage.en);
    }
  }
}
