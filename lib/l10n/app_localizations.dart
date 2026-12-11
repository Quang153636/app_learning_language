// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('vi')];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'LingoLens'**
  String get appTitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Học ngoại ngữ từ\nthế giới xung quanh'**
  String get welcomeTitle;

  /// No description provided for @welcomeBrand.
  ///
  /// In vi, this message translates to:
  /// **'LingoLens AI'**
  String get welcomeBrand;

  /// No description provided for @welcomeLanguageCount.
  ///
  /// In vi, this message translates to:
  /// **'4 ngôn ngữ'**
  String get welcomeLanguageCount;

  /// No description provided for @welcomeDescription.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ảnh đồ vật quen thuộc mỗi ngày để AI tạo thẻ từ vựng, phát âm chuẩn và ôn tập thông minh theo ngôn ngữ bạn chọn.'**
  String get welcomeDescription;

  /// No description provided for @welcomeIllustrationSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Minh họa quét đồ vật bằng điện thoại'**
  String get welcomeIllustrationSemantics;

  /// No description provided for @welcomeLanguageEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh · EN'**
  String get welcomeLanguageEnglish;

  /// No description provided for @welcomeLanguageChinese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Trung · ZH'**
  String get welcomeLanguageChinese;

  /// No description provided for @welcomeLanguageJapanese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Nhật · JA'**
  String get welcomeLanguageJapanese;

  /// No description provided for @welcomeLanguageKorean.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Hàn · KO'**
  String get welcomeLanguageKorean;

  /// No description provided for @welcomeStartLearning.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu học'**
  String get welcomeStartLearning;

  /// No description provided for @welcomeLogin.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản? Đăng nhập'**
  String get welcomeLogin;

  /// No description provided for @welcomeLoginPending.
  ///
  /// In vi, this message translates to:
  /// **'Màn hình đăng nhập sẽ có trong giai đoạn tiếp theo.'**
  String get welcomeLoginPending;

  /// No description provided for @registerBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get registerBack;

  /// No description provided for @registerHeader.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get registerHeader;

  /// No description provided for @registerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký LingoLens AI'**
  String get registerTitle;

  /// No description provided for @registerDescription.
  ///
  /// In vi, this message translates to:
  /// **'Một tài khoản duy nhất để lưu giữ tiến độ riêng cho từng ngôn ngữ bạn học.'**
  String get registerDescription;

  /// No description provided for @registerNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Họ và tên'**
  String get registerNameLabel;

  /// No description provided for @registerNameHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập họ và tên'**
  String get registerNameHint;

  /// No description provided for @registerNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập họ và tên.'**
  String get registerNameRequired;

  /// No description provided for @registerEmailLabel.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ email'**
  String get registerEmailLabel;

  /// No description provided for @registerEmailHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập địa chỉ email'**
  String get registerEmailHint;

  /// No description provided for @registerEmailRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập địa chỉ email.'**
  String get registerEmailRequired;

  /// No description provided for @registerEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập địa chỉ email hợp lệ.'**
  String get registerEmailInvalid;

  /// No description provided for @registerPasswordLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get registerPasswordLabel;

  /// No description provided for @registerPasswordHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mật khẩu'**
  String get registerPasswordHint;

  /// No description provided for @registerPasswordRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mật khẩu.'**
  String get registerPasswordRequired;

  /// No description provided for @registerConfirmationLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mật khẩu'**
  String get registerConfirmationLabel;

  /// No description provided for @registerConfirmationHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mật khẩu'**
  String get registerConfirmationHint;

  /// No description provided for @registerConfirmationRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng xác nhận mật khẩu.'**
  String get registerConfirmationRequired;

  /// No description provided for @registerPasswordsDoNotMatch.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu xác nhận chưa khớp.'**
  String get registerPasswordsDoNotMatch;

  /// No description provided for @registerShowPassword.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get registerShowPassword;

  /// No description provided for @registerHidePassword.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get registerHidePassword;

  /// No description provided for @registerConsentPrefix.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đồng ý với '**
  String get registerConsentPrefix;

  /// No description provided for @registerTermsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng'**
  String get registerTermsLabel;

  /// No description provided for @registerConsentConnector.
  ///
  /// In vi, this message translates to:
  /// **' và '**
  String get registerConsentConnector;

  /// No description provided for @registerPrivacyLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách bảo mật'**
  String get registerPrivacyLabel;

  /// No description provided for @registerConsentSuffix.
  ///
  /// In vi, this message translates to:
  /// **' của LingoLens AI.'**
  String get registerConsentSuffix;

  /// No description provided for @registerPolicyLinksSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Xem trạng thái Điều khoản sử dụng và Chính sách bảo mật'**
  String get registerPolicyLinksSemantics;

  /// No description provided for @registerPoliciesPending.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản sử dụng và Chính sách bảo mật chưa được liên kết.'**
  String get registerPoliciesPending;

  /// No description provided for @registerConsentRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng xác nhận đồng ý để tiếp tục.'**
  String get registerConsentRequired;

  /// No description provided for @registerSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký tài khoản'**
  String get registerSubmit;

  /// No description provided for @registerSubmissionPending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký chưa được tích hợp. Thông tin chưa được gửi hoặc lưu.'**
  String get registerSubmissionPending;

  /// No description provided for @registerOrContinue.
  ///
  /// In vi, this message translates to:
  /// **'hoặc tiếp tục với'**
  String get registerOrContinue;

  /// No description provided for @registerGoogle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký bằng Google'**
  String get registerGoogle;

  /// No description provided for @registerGooglePending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký bằng Google chưa được tích hợp.'**
  String get registerGooglePending;

  /// No description provided for @registerHasAccount.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản?'**
  String get registerHasAccount;

  /// No description provided for @registerLogin.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập ngay'**
  String get registerLogin;

  /// No description provided for @registerLoginPending.
  ///
  /// In vi, this message translates to:
  /// **'Màn hình đăng nhập sẽ có trong giai đoạn tiếp theo.'**
  String get registerLoginPending;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
