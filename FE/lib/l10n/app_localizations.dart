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

  /// No description provided for @loginBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get loginBack;

  /// No description provided for @loginHeader.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get loginHeader;

  /// No description provided for @loginTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chào mừng trở lại'**
  String get loginTitle;

  /// No description provided for @loginDescription.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để tiếp tục chuỗi ngày học và đồng bộ từ vựng trên mọi ngôn ngữ của bạn.'**
  String get loginDescription;

  /// No description provided for @loginEmailLabel.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ email'**
  String get loginEmailLabel;

  /// No description provided for @loginEmailHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập địa chỉ email'**
  String get loginEmailHint;

  /// No description provided for @loginEmailRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập địa chỉ email.'**
  String get loginEmailRequired;

  /// No description provided for @loginEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập địa chỉ email hợp lệ.'**
  String get loginEmailInvalid;

  /// No description provided for @loginPasswordLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get loginPasswordLabel;

  /// No description provided for @loginPasswordHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mật khẩu'**
  String get loginPasswordHint;

  /// No description provided for @loginPasswordRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mật khẩu.'**
  String get loginPasswordRequired;

  /// No description provided for @loginShowPassword.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get loginShowPassword;

  /// No description provided for @loginHidePassword.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get loginHidePassword;

  /// No description provided for @loginRememberMe.
  ///
  /// In vi, this message translates to:
  /// **'Ghi nhớ đăng nhập'**
  String get loginRememberMe;

  /// No description provided for @loginForgotPassword.
  ///
  /// In vi, this message translates to:
  /// **'Quên mật khẩu?'**
  String get loginForgotPassword;

  /// No description provided for @loginForgotPasswordPending.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục mật khẩu chưa được tích hợp.'**
  String get loginForgotPasswordPending;

  /// No description provided for @loginSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get loginSubmit;

  /// No description provided for @loginSubmissionPending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập chưa được tích hợp. Thông tin chưa được gửi hoặc lưu.'**
  String get loginSubmissionPending;

  /// No description provided for @loginSocialDivider.
  ///
  /// In vi, this message translates to:
  /// **'hoặc đăng nhập nhanh với'**
  String get loginSocialDivider;

  /// No description provided for @loginGoogle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Google'**
  String get loginGoogle;

  /// No description provided for @loginGooglePending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập bằng Google chưa được tích hợp.'**
  String get loginGooglePending;

  /// No description provided for @loginApple.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Apple'**
  String get loginApple;

  /// No description provided for @loginApplePending.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập bằng Apple chưa được tích hợp.'**
  String get loginApplePending;

  /// No description provided for @loginNoAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản?'**
  String get loginNoAccount;

  /// No description provided for @loginRegister.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký ngay'**
  String get loginRegister;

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

  /// No description provided for @chooseLanguageBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get chooseLanguageBack;

  /// No description provided for @chooseLanguageStep.
  ///
  /// In vi, this message translates to:
  /// **'Bước 1 / 1'**
  String get chooseLanguageStep;

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn muốn học ngôn ngữ nào?'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageDescription.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể thay đổi ngôn ngữ bất cứ lúc nào. Tiến độ mỗi ngôn ngữ được lưu riêng biệt.'**
  String get chooseLanguageDescription;

  /// No description provided for @chooseLanguageEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh'**
  String get chooseLanguageEnglish;

  /// No description provided for @chooseLanguageEnglishDescription.
  ///
  /// In vi, this message translates to:
  /// **'English · Phổ biến nhất'**
  String get chooseLanguageEnglishDescription;

  /// No description provided for @chooseLanguageChinese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Trung'**
  String get chooseLanguageChinese;

  /// No description provided for @chooseLanguageChineseDescription.
  ///
  /// In vi, this message translates to:
  /// **'中文 (Giản thể) · Pinyin & Hán tự'**
  String get chooseLanguageChineseDescription;

  /// No description provided for @chooseLanguageJapanese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Nhật'**
  String get chooseLanguageJapanese;

  /// No description provided for @chooseLanguageJapaneseDescription.
  ///
  /// In vi, this message translates to:
  /// **'日本語 · Hiragana, Katakana & Kanji'**
  String get chooseLanguageJapaneseDescription;

  /// No description provided for @chooseLanguageKorean.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Hàn'**
  String get chooseLanguageKorean;

  /// No description provided for @chooseLanguageKoreanDescription.
  ///
  /// In vi, this message translates to:
  /// **'한국어 · Hangul & Romanization'**
  String get chooseLanguageKoreanDescription;

  /// No description provided for @chooseLanguageDailyGoal.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu mỗi ngày'**
  String get chooseLanguageDailyGoal;

  /// No description provided for @chooseLanguageRecommended.
  ///
  /// In vi, this message translates to:
  /// **'Khuyên dùng'**
  String get chooseLanguageRecommended;

  /// No description provided for @chooseLanguageGoalLabel.
  ///
  /// In vi, this message translates to:
  /// **'{count} từ/ngày'**
  String chooseLanguageGoalLabel(int count);

  /// No description provided for @chooseLanguageContinue.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu hành trình'**
  String get chooseLanguageContinue;

  /// No description provided for @chooseLanguagePreviewSelection.
  ///
  /// In vi, this message translates to:
  /// **'Bản xem trước: {language}, mục tiêu {goal} từ/ngày.'**
  String chooseLanguagePreviewSelection(String language, int goal);

  /// No description provided for @chooseLanguageHomeUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Bản xem trước Trang chủ cho {language} chưa được triển khai.'**
  String chooseLanguageHomeUnavailable(String language);

  /// No description provided for @homeGreeting.
  ///
  /// In vi, this message translates to:
  /// **'Chào {name}!'**
  String homeGreeting(String name);

  /// No description provided for @homeEnvironment.
  ///
  /// In vi, this message translates to:
  /// **'Môi trường {language}'**
  String homeEnvironment(String language);

  /// No description provided for @homeAvatarSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện của {name}'**
  String homeAvatarSemantics(String name);

  /// No description provided for @homeEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh'**
  String get homeEnglish;

  /// No description provided for @homeChinese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Trung'**
  String get homeChinese;

  /// No description provided for @homeStreakDays.
  ///
  /// In vi, this message translates to:
  /// **'{days} ngày'**
  String homeStreakDays(int days);

  /// No description provided for @homeStreakLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi học'**
  String get homeStreakLabel;

  /// No description provided for @homeXpLabel.
  ///
  /// In vi, this message translates to:
  /// **'XP {language}'**
  String homeXpLabel(String language);

  /// No description provided for @homeRankName.
  ///
  /// In vi, this message translates to:
  /// **'Hạng {rank}'**
  String homeRankName(String rank);

  /// No description provided for @homeLeagueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giải đấu {language}'**
  String homeLeagueLabel(String language);

  /// No description provided for @homeCameraBadge.
  ///
  /// In vi, this message translates to:
  /// **'AI Camera · {language}'**
  String homeCameraBadge(String language);

  /// No description provided for @homeHeroEnglishTitle.
  ///
  /// In vi, this message translates to:
  /// **'Học từ vựng qua hình ảnh'**
  String get homeHeroEnglishTitle;

  /// No description provided for @homeHeroEnglishDescription.
  ///
  /// In vi, this message translates to:
  /// **'Chụp đồ vật xung quanh để nhận diện và tạo thẻ từ vựng Tiếng Anh tức thì.'**
  String get homeHeroEnglishDescription;

  /// No description provided for @homeHeroChineseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Học Hán tự qua hình ảnh'**
  String get homeHeroChineseTitle;

  /// No description provided for @homeHeroChineseDescription.
  ///
  /// In vi, this message translates to:
  /// **'Quét đồ vật để nhận chữ Hán giản thể, phiên âm Pinyin và ví dụ tiếng Trung.'**
  String get homeHeroChineseDescription;

  /// No description provided for @homeCameraAction.
  ///
  /// In vi, this message translates to:
  /// **'Quét đồ vật ngay'**
  String get homeCameraAction;

  /// No description provided for @homeDailyGoalTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu hôm nay'**
  String get homeDailyGoalTitle;

  /// No description provided for @homeGoalProgress.
  ///
  /// In vi, this message translates to:
  /// **'{current} / {goal} từ'**
  String homeGoalProgress(int current, int goal);

  /// No description provided for @homeGoalProgressSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay đã học {current} trên mục tiêu {goal} từ'**
  String homeGoalProgressSemantics(int current, int goal);

  /// No description provided for @homeLearnedLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đã học'**
  String get homeLearnedLabel;

  /// No description provided for @homeReviewDueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cần ôn tập'**
  String get homeReviewDueLabel;

  /// No description provided for @homeFlashcardReviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ôn tập Flashcard'**
  String get homeFlashcardReviewTitle;

  /// No description provided for @homeFlashcardReviewDescription.
  ///
  /// In vi, this message translates to:
  /// **'{count} từ {language} đến hạn hôm nay'**
  String homeFlashcardReviewDescription(int count, String language);

  /// No description provided for @homeReviewAction.
  ///
  /// In vi, this message translates to:
  /// **'Ôn ngay'**
  String get homeReviewAction;

  /// No description provided for @homeLeaderboardShort.
  ///
  /// In vi, this message translates to:
  /// **'BXH'**
  String get homeLeaderboardShort;

  /// No description provided for @homeLeagueProgress.
  ///
  /// In vi, this message translates to:
  /// **'Còn {xp} XP lên hạng {rank}'**
  String homeLeagueProgress(int xp, String rank);

  /// No description provided for @homeCommunityMembers.
  ///
  /// In vi, this message translates to:
  /// **'{count} TV'**
  String homeCommunityMembers(int count);

  /// No description provided for @homeCommunityTitleEnglish.
  ///
  /// In vi, this message translates to:
  /// **'IELTS Vocab Club'**
  String get homeCommunityTitleEnglish;

  /// No description provided for @homeCommunityDescriptionEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm Tiếng Anh của bạn'**
  String get homeCommunityDescriptionEnglish;

  /// No description provided for @homeCommunityTitleChinese.
  ///
  /// In vi, this message translates to:
  /// **'Học tiếng Trung HSK 1'**
  String get homeCommunityTitleChinese;

  /// No description provided for @homeCommunityDescriptionChinese.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm Tiếng Trung của bạn'**
  String get homeCommunityDescriptionChinese;

  /// No description provided for @homeTabHome.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get homeTabHome;

  /// No description provided for @homeTabLearning.
  ///
  /// In vi, this message translates to:
  /// **'Học tập'**
  String get homeTabLearning;

  /// No description provided for @homeTabCommunity.
  ///
  /// In vi, this message translates to:
  /// **'Cộng đồng'**
  String get homeTabCommunity;

  /// No description provided for @homeTabProfile.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get homeTabProfile;

  /// No description provided for @homeBack.
  ///
  /// In vi, this message translates to:
  /// **'Trang trước'**
  String get homeBack;

  /// No description provided for @homeNotifications.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get homeNotifications;

  /// No description provided for @homeNotificationsUnread.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo, có mục chưa đọc'**
  String get homeNotificationsUnread;

  /// No description provided for @homeSwitchLanguageHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhấn để chuyển môi trường học tập.'**
  String get homeSwitchLanguageHint;

  /// No description provided for @homeNotificationsPending.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo chưa có màn hình trong bản xem trước.'**
  String get homeNotificationsPending;

  /// No description provided for @homeCameraPending.
  ///
  /// In vi, this message translates to:
  /// **'Camera AI chưa có màn hình trong bản xem trước.'**
  String get homeCameraPending;

  /// No description provided for @homeReviewPending.
  ///
  /// In vi, this message translates to:
  /// **'Màn hình ôn tập chưa có trong bản xem trước.'**
  String get homeReviewPending;

  /// No description provided for @homeLeaguePending.
  ///
  /// In vi, this message translates to:
  /// **'Màn hình giải đấu chưa có trong bản xem trước.'**
  String get homeLeaguePending;

  /// No description provided for @homeCommunityPending.
  ///
  /// In vi, this message translates to:
  /// **'Màn hình cộng đồng chưa có trong bản xem trước.'**
  String get homeCommunityPending;

  /// No description provided for @homeLearningPending.
  ///
  /// In vi, this message translates to:
  /// **'Mục Học tập chưa có trong bản xem trước.'**
  String get homeLearningPending;

  /// No description provided for @homeProfilePending.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ chưa có màn hình trong bản xem trước.'**
  String get homeProfilePending;

  /// No description provided for @switchEnvironmentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Môi trường học tập'**
  String get switchEnvironmentTitle;

  /// No description provided for @switchEnvironmentClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get switchEnvironmentClose;

  /// No description provided for @switchEnvironmentDataNotice.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu từ vựng, chuỗi ngày học và XP của từng ngôn ngữ được lưu độc lập và không bị ghi đè khi bạn chuyển đổi.'**
  String get switchEnvironmentDataNotice;

  /// No description provided for @switchEnvironmentActiveLabel.
  ///
  /// In vi, this message translates to:
  /// **'ĐANG HOẠT ĐỘNG'**
  String get switchEnvironmentActiveLabel;

  /// No description provided for @switchEnvironmentOtherLabel.
  ///
  /// In vi, this message translates to:
  /// **'NGÔN NGỮ KHÁC'**
  String get switchEnvironmentOtherLabel;

  /// No description provided for @switchEnvironmentEnglishName.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh · English'**
  String get switchEnvironmentEnglishName;

  /// No description provided for @switchEnvironmentChineseName.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Trung · 中文'**
  String get switchEnvironmentChineseName;

  /// No description provided for @switchEnvironmentJapaneseName.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Nhật · 日本語'**
  String get switchEnvironmentJapaneseName;

  /// No description provided for @switchEnvironmentKoreanName.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Hàn · 한국어'**
  String get switchEnvironmentKoreanName;

  /// No description provided for @switchEnvironmentSummary.
  ///
  /// In vi, this message translates to:
  /// **'{words} từ · {xp} XP · Chuỗi {streak} ngày'**
  String switchEnvironmentSummary(int words, String xp, int streak);

  /// No description provided for @switchEnvironmentActiveSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Môi trường đang hoạt động: {languageName}. {summary}'**
  String switchEnvironmentActiveSemantics(String languageName, String summary);

  /// No description provided for @switchEnvironmentOtherSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Chọn môi trường {languageName}. {summary}'**
  String switchEnvironmentOtherSemantics(String languageName, String summary);

  /// No description provided for @switchEnvironmentSelectAction.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển'**
  String get switchEnvironmentSelectAction;

  /// No description provided for @switchEnvironmentCurrent.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoạt động'**
  String get switchEnvironmentCurrent;

  /// No description provided for @switchEnvironmentNotStarted.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bắt đầu · Thêm ngôn ngữ'**
  String get switchEnvironmentNotStarted;

  /// No description provided for @switchEnvironmentAddSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Thêm môi trường {languageName}'**
  String switchEnvironmentAddSemantics(String languageName);

  /// No description provided for @switchEnvironmentAddPending.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể thêm môi trường {languageCode} trong bản xem trước.'**
  String switchEnvironmentAddPending(String languageCode);

  /// No description provided for @switchEnvironmentConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển sang {languageName}'**
  String switchEnvironmentConfirm(String languageName);

  /// No description provided for @cameraRouteSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Camera AI, môi trường {language}'**
  String cameraRouteSemantics(String language);

  /// No description provided for @cameraClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng camera'**
  String get cameraClose;

  /// No description provided for @cameraFlashOff.
  ///
  /// In vi, this message translates to:
  /// **'Đèn flash đang tắt'**
  String get cameraFlashOff;

  /// No description provided for @cameraFlashOn.
  ///
  /// In vi, this message translates to:
  /// **'Đèn flash đang bật'**
  String get cameraFlashOn;

  /// No description provided for @cameraPreviewImage.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh họa kết quả nhận diện vật thể'**
  String get cameraPreviewImage;

  /// No description provided for @cameraObjectSemantics.
  ///
  /// In vi, this message translates to:
  /// **'{label}, độ tin cậy {confidence} phần trăm'**
  String cameraObjectSemantics(String label, int confidence);

  /// No description provided for @cameraDetectedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận diện {count} đồ vật'**
  String cameraDetectedCount(int count);

  /// No description provided for @cameraSelectedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn: {count}'**
  String cameraSelectedCount(int count);

  /// No description provided for @cameraDetectionInstructions.
  ///
  /// In vi, this message translates to:
  /// **'Chạm vào khung trên ảnh hoặc tên bên dưới để chọn từ muốn học. Nếu AI nhận diện chưa đúng, bạn có thể sửa ở bước tiếp theo.'**
  String get cameraDetectionInstructions;

  /// No description provided for @cameraRetake.
  ///
  /// In vi, this message translates to:
  /// **'Chụp lại'**
  String get cameraRetake;

  /// No description provided for @cameraCreateVocabulary.
  ///
  /// In vi, this message translates to:
  /// **'Tạo từ vựng'**
  String get cameraCreateVocabulary;

  /// No description provided for @vocabularyInvalidPreview.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu xem trước không hợp lệ.'**
  String get vocabularyInvalidPreview;

  /// No description provided for @vocabularyLanguageTag.
  ///
  /// In vi, this message translates to:
  /// **'{language} · {code}'**
  String vocabularyLanguageTag(String language, String code);

  /// No description provided for @vocabularyConfidence.
  ///
  /// In vi, this message translates to:
  /// **'Độ tin cậy {confidence}%'**
  String vocabularyConfidence(int confidence);

  /// No description provided for @vocabularyMeaningHeading.
  ///
  /// In vi, this message translates to:
  /// **'NGHĨA TIẾNG VIỆT'**
  String get vocabularyMeaningHeading;

  /// No description provided for @vocabularyExampleHeading.
  ///
  /// In vi, this message translates to:
  /// **'VÍ DỤ MẪU'**
  String get vocabularyExampleHeading;

  /// No description provided for @vocabularyBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get vocabularyBack;

  /// No description provided for @vocabularyEdit.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa từ vựng'**
  String get vocabularyEdit;

  /// No description provided for @vocabularyPronunciation.
  ///
  /// In vi, this message translates to:
  /// **'Nghe phát âm'**
  String get vocabularyPronunciation;

  /// No description provided for @vocabularyExampleAudio.
  ///
  /// In vi, this message translates to:
  /// **'Nghe'**
  String get vocabularyExampleAudio;

  /// No description provided for @vocabularySave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu từ vựng'**
  String get vocabularySave;

  /// No description provided for @vocabularyAddToCollection.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào bộ'**
  String get vocabularyAddToCollection;

  /// No description provided for @vocabularyFlashcard.
  ///
  /// In vi, this message translates to:
  /// **'Học ngay với Flashcard'**
  String get vocabularyFlashcard;

  /// No description provided for @vocabularyScanAnother.
  ///
  /// In vi, this message translates to:
  /// **'Quét đồ vật khác'**
  String get vocabularyScanAnother;

  /// No description provided for @vocabularyIntegrationPending.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng này chưa được tích hợp trong bản xem trước.'**
  String get vocabularyIntegrationPending;

  /// No description provided for @vocabularyImageSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh họa cho từ {word}'**
  String vocabularyImageSemantics(String word);

  /// No description provided for @vocabularyRouteSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả từ vựng trong môi trường {language}'**
  String vocabularyRouteSemantics(String language);

  /// No description provided for @flashcardClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng Flashcard'**
  String get flashcardClose;

  /// No description provided for @flashcardRouteSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Ôn tập Flashcard trong môi trường {language}'**
  String flashcardRouteSemantics(String language);

  /// No description provided for @flashcardFront.
  ///
  /// In vi, this message translates to:
  /// **'Mặt trước'**
  String get flashcardFront;

  /// No description provided for @flashcardBack.
  ///
  /// In vi, this message translates to:
  /// **'Mặt sau'**
  String get flashcardBack;

  /// No description provided for @flashcardFlip.
  ///
  /// In vi, this message translates to:
  /// **'Lật thẻ'**
  String get flashcardFlip;

  /// No description provided for @flashcardFlipHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm thẻ để lật xem nghĩa'**
  String get flashcardFlipHint;

  /// No description provided for @flashcardProgress.
  ///
  /// In vi, this message translates to:
  /// **'Tiến độ Flashcard'**
  String get flashcardProgress;

  /// No description provided for @flashcardPrevious.
  ///
  /// In vi, this message translates to:
  /// **'Thẻ trước'**
  String get flashcardPrevious;

  /// No description provided for @flashcardNext.
  ///
  /// In vi, this message translates to:
  /// **'Thẻ tiếp'**
  String get flashcardNext;

  /// No description provided for @flashcardForgot.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhớ'**
  String get flashcardForgot;

  /// No description provided for @flashcardRemembered.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhớ'**
  String get flashcardRemembered;

  /// No description provided for @flashcardAudioPending.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh phát âm chưa được tích hợp trong bản xem trước.'**
  String get flashcardAudioPending;

  /// No description provided for @communityEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Cộng đồng Tiếng Anh'**
  String get communityEnglish;

  /// No description provided for @communityChinese.
  ///
  /// In vi, this message translates to:
  /// **'Cộng đồng Tiếng Trung'**
  String get communityChinese;

  /// No description provided for @communityPosts.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết'**
  String get communityPosts;

  /// No description provided for @communityGroups.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm học'**
  String get communityGroups;

  /// No description provided for @communityLeagues.
  ///
  /// In vi, this message translates to:
  /// **'Giải đấu'**
  String get communityLeagues;

  /// No description provided for @communityNewest.
  ///
  /// In vi, this message translates to:
  /// **'Mới nhất'**
  String get communityNewest;

  /// No description provided for @communityPopular.
  ///
  /// In vi, this message translates to:
  /// **'Nổi bật'**
  String get communityPopular;

  /// No description provided for @communityImages.
  ///
  /// In vi, this message translates to:
  /// **'Có hình ảnh'**
  String get communityImages;

  /// No description provided for @communityCompose.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ mẹo học hoặc ảnh của bạn'**
  String get communityCompose;

  /// No description provided for @communityCreate.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài'**
  String get communityCreate;

  /// No description provided for @communityPending.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng này đang chờ triển khai. Đây là giao diện xem trước.'**
  String get communityPending;

  /// No description provided for @communityLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn môi trường cộng đồng'**
  String get communityLanguage;

  /// No description provided for @communityLike.
  ///
  /// In vi, this message translates to:
  /// **'Thích bài viết'**
  String get communityLike;

  /// No description provided for @communityBookmark.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu bài viết'**
  String get communityBookmark;

  /// No description provided for @communityShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ'**
  String get communityShare;

  /// No description provided for @communityMore.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn bài viết'**
  String get communityMore;

  /// No description provided for @communityImage.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh họa góc học tập'**
  String get communityImage;

  /// No description provided for @communityEnglishOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ hiển thị bài viết Tiếng Anh'**
  String get communityEnglishOnly;

  /// No description provided for @communityChineseOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ hiển thị bài viết Tiếng Trung'**
  String get communityChineseOnly;

  /// No description provided for @createPostTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo bài viết'**
  String get createPostTitle;

  /// No description provided for @createPostClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get createPostClose;

  /// No description provided for @createPostDestination.
  ///
  /// In vi, this message translates to:
  /// **'Đăng vào:'**
  String get createPostDestination;

  /// No description provided for @createPostTopic.
  ///
  /// In vi, this message translates to:
  /// **'Chủ đề bài viết'**
  String get createPostTopic;

  /// No description provided for @createPostTopicMemory.
  ///
  /// In vi, this message translates to:
  /// **'Mẹo ghi nhớ'**
  String get createPostTopicMemory;

  /// No description provided for @createPostTopicPronunciation.
  ///
  /// In vi, this message translates to:
  /// **'Luyện phát âm'**
  String get createPostTopicPronunciation;

  /// No description provided for @createPostTopicVocabulary.
  ///
  /// In vi, this message translates to:
  /// **'Bộ từ vựng'**
  String get createPostTopicVocabulary;

  /// No description provided for @createPostFieldTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề'**
  String get createPostFieldTitle;

  /// No description provided for @createPostFieldContent.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung chia sẻ'**
  String get createPostFieldContent;

  /// No description provided for @createPostSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài viết'**
  String get createPostSubmit;

  /// No description provided for @createPostAttachmentCount.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đính kèm ({count}/4)'**
  String createPostAttachmentCount(int count);

  /// No description provided for @createPostRemoveImage.
  ///
  /// In vi, this message translates to:
  /// **'Xóa ảnh'**
  String get createPostRemoveImage;

  /// No description provided for @createPostAddImage.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get createPostAddImage;

  /// No description provided for @createPostTakePhoto.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ảnh'**
  String get createPostTakePhoto;

  /// No description provided for @createPostImageSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh họa bài viết'**
  String get createPostImageSemantics;

  /// No description provided for @postDetailBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get postDetailBack;

  /// No description provided for @postDetailTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết'**
  String get postDetailTitle;

  /// No description provided for @postDetailComments.
  ///
  /// In vi, this message translates to:
  /// **'Bình luận'**
  String get postDetailComments;

  /// No description provided for @postDetailMissing.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết không tồn tại trong preview'**
  String get postDetailMissing;

  /// No description provided for @postDetailLikes.
  ///
  /// In vi, this message translates to:
  /// **'{count} thích'**
  String postDetailLikes(int count);

  /// No description provided for @postDetailCommentCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} bình luận'**
  String postDetailCommentCount(int count);

  /// No description provided for @postDetailCommentLikes.
  ///
  /// In vi, this message translates to:
  /// **'Thích ({count})'**
  String postDetailCommentLikes(int count);

  /// No description provided for @postDetailReply.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời'**
  String get postDetailReply;

  /// No description provided for @postDetailReplyingTo.
  ///
  /// In vi, this message translates to:
  /// **'Đang trả lời {author}'**
  String postDetailReplyingTo(String author);

  /// No description provided for @postDetailCommentHint.
  ///
  /// In vi, this message translates to:
  /// **'Viết bình luận của bạn...'**
  String get postDetailCommentHint;

  /// No description provided for @postDetailSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi bình luận'**
  String get postDetailSend;

  /// No description provided for @postDetailReport.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo bài viết'**
  String get postDetailReport;

  /// No description provided for @profileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ cá nhân'**
  String get profileTitle;

  /// No description provided for @profileGlobal.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản toàn cầu'**
  String get profileGlobal;

  /// No description provided for @profileTheme.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện Sáng / Tối'**
  String get profileTheme;

  /// No description provided for @themeAlwaysLight.
  ///
  /// In vi, this message translates to:
  /// **'Luôn dùng giao diện Sáng'**
  String get themeAlwaysLight;

  /// No description provided for @themeAlwaysDark.
  ///
  /// In vi, this message translates to:
  /// **'Luôn dùng giao diện Tối'**
  String get themeAlwaysDark;

  /// No description provided for @themeFollowSystem.
  ///
  /// In vi, this message translates to:
  /// **'Theo cài đặt hệ thống'**
  String get themeFollowSystem;

  /// No description provided for @themeLightHint.
  ///
  /// In vi, this message translates to:
  /// **'Nền sáng dịu mát, phù hợp ban ngày'**
  String get themeLightHint;

  /// No description provided for @themeDarkHint.
  ///
  /// In vi, this message translates to:
  /// **'Giảm chói khi học từ vựng buổi tối'**
  String get themeDarkHint;

  /// No description provided for @themeSystemHint.
  ///
  /// In vi, this message translates to:
  /// **'Tự động đồng bộ theo thiết bị iOS / Android'**
  String get themeSystemHint;

  /// No description provided for @themeLightPreview.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ Sáng'**
  String get themeLightPreview;

  /// No description provided for @themeDarkPreview.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ Tối'**
  String get themeDarkPreview;

  /// No description provided for @themeApply.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng cho toàn bộ ứng dụng'**
  String get themeApply;

  /// No description provided for @themeBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get themeBack;

  /// No description provided for @profileTotalWords.
  ///
  /// In vi, this message translates to:
  /// **'Tổng từ vựng'**
  String get profileTotalWords;

  /// No description provided for @profileTotalXp.
  ///
  /// In vi, this message translates to:
  /// **'Tổng XP'**
  String get profileTotalXp;

  /// No description provided for @profileAchievements.
  ///
  /// In vi, this message translates to:
  /// **'Thành tựu'**
  String get profileAchievements;

  /// No description provided for @profileEdit.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get profileEdit;

  /// No description provided for @profileLanguages.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ đang học'**
  String get profileLanguages;

  /// No description provided for @profileAddLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ngôn ngữ'**
  String get profileAddLanguage;

  /// No description provided for @profileSelected.
  ///
  /// In vi, this message translates to:
  /// **'Đang chọn'**
  String get profileSelected;

  /// No description provided for @profileEnvironmentSummary.
  ///
  /// In vi, this message translates to:
  /// **'{words} từ · {xp} XP · Chuỗi {days} ngày'**
  String profileEnvironmentSummary(int words, String xp, int days);

  /// No description provided for @profilePosts.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết cộng đồng của tôi'**
  String get profilePosts;

  /// No description provided for @profileGroups.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm học & Bạn bè của tôi'**
  String get profileGroups;

  /// No description provided for @profileSecurity.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt & Bảo mật tài khoản'**
  String get profileSecurity;

  /// No description provided for @profileLogout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get profileLogout;

  /// No description provided for @libraryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ vựng của tôi'**
  String get libraryTitle;

  /// No description provided for @libraryWords.
  ///
  /// In vi, this message translates to:
  /// **'từ'**
  String get libraryWords;

  /// No description provided for @libraryTheme.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện tối đang chờ triển khai'**
  String get libraryTheme;

  /// No description provided for @librarySelectLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngôn ngữ học'**
  String get librarySelectLanguage;

  /// No description provided for @libraryFlashcardDetail.
  ///
  /// In vi, this message translates to:
  /// **'Ôn tập ngắt quãng'**
  String get libraryFlashcardDetail;

  /// No description provided for @libraryQuiz.
  ///
  /// In vi, this message translates to:
  /// **'Trắc nghiệm'**
  String get libraryQuiz;

  /// No description provided for @libraryQuizDetail.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra nhanh'**
  String get libraryQuizDetail;

  /// No description provided for @libraryQuestions.
  ///
  /// In vi, this message translates to:
  /// **'câu'**
  String get libraryQuestions;

  /// No description provided for @librarySearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm từ vựng {language} hoặc nghĩa...'**
  String librarySearch(String language);

  /// No description provided for @libraryAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get libraryAll;

  /// No description provided for @libraryReview.
  ///
  /// In vi, this message translates to:
  /// **'Cần ôn'**
  String get libraryReview;

  /// No description provided for @libraryLearned.
  ///
  /// In vi, this message translates to:
  /// **'Đã thuộc'**
  String get libraryLearned;

  /// No description provided for @libraryLearning.
  ///
  /// In vi, this message translates to:
  /// **'Đang học'**
  String get libraryLearning;

  /// No description provided for @libraryCollections.
  ///
  /// In vi, this message translates to:
  /// **'Bộ sưu tập'**
  String get libraryCollections;

  /// No description provided for @librarySetCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} bộ từ'**
  String librarySetCount(int count);

  /// No description provided for @libraryRecent.
  ///
  /// In vi, this message translates to:
  /// **'Lưu gần đây'**
  String get libraryRecent;

  /// No description provided for @libraryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy từ vựng'**
  String get libraryEmpty;

  /// No description provided for @libraryPronunciation.
  ///
  /// In vi, this message translates to:
  /// **'Phát âm đang chờ tích hợp'**
  String get libraryPronunciation;

  /// No description provided for @studyGroupsMyGroups.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm học của tôi'**
  String get studyGroupsMyGroups;

  /// No description provided for @studyGroupsFriends.
  ///
  /// In vi, this message translates to:
  /// **'Bạn bè của tôi'**
  String get studyGroupsFriends;

  /// No description provided for @studyGroupsPeople.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất kết bạn'**
  String get studyGroupsPeople;

  /// No description provided for @studyGroupsSuggested.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm gợi ý cho bạn'**
  String get studyGroupsSuggested;

  /// No description provided for @studyGroupsSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm bạn học hoặc nhóm {language}...'**
  String studyGroupsSearch(String language);

  /// No description provided for @studyGroupsCreate.
  ///
  /// In vi, this message translates to:
  /// **'Lập nhóm mới'**
  String get studyGroupsCreate;

  /// No description provided for @createStudyGroupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lập nhóm học mới'**
  String get createStudyGroupTitle;

  /// No description provided for @createStudyGroupBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại cộng đồng'**
  String get createStudyGroupBack;

  /// No description provided for @createStudyGroupLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ nhóm: {language}'**
  String createStudyGroupLanguage(String language);

  /// No description provided for @createStudyGroupName.
  ///
  /// In vi, this message translates to:
  /// **'Tên nhóm học'**
  String get createStudyGroupName;

  /// No description provided for @createStudyGroupGoal.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả mục tiêu'**
  String get createStudyGroupGoal;

  /// No description provided for @createStudyGroupTopic.
  ///
  /// In vi, this message translates to:
  /// **'Chủ đề nhóm'**
  String get createStudyGroupTopic;

  /// No description provided for @createStudyGroupTopicDaily.
  ///
  /// In vi, this message translates to:
  /// **'Từ vựng hằng ngày'**
  String get createStudyGroupTopicDaily;

  /// No description provided for @createStudyGroupTopicIelts.
  ///
  /// In vi, this message translates to:
  /// **'IELTS'**
  String get createStudyGroupTopicIelts;

  /// No description provided for @createStudyGroupTopicHsk.
  ///
  /// In vi, this message translates to:
  /// **'HSK'**
  String get createStudyGroupTopicHsk;

  /// No description provided for @createStudyGroupTopicPronunciation.
  ///
  /// In vi, this message translates to:
  /// **'Phát âm'**
  String get createStudyGroupTopicPronunciation;

  /// No description provided for @createStudyGroupQrTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mã QR mời vào nhóm'**
  String get createStudyGroupQrTitle;

  /// No description provided for @createStudyGroupQrPreview.
  ///
  /// In vi, this message translates to:
  /// **'Hình minh họa mã QR xem trước, không thể quét'**
  String get createStudyGroupQrPreview;

  /// No description provided for @createStudyGroupQrHint.
  ///
  /// In vi, this message translates to:
  /// **'Mã minh họa xem trước; lời mời sẽ khả dụng sau khi tính năng tạo nhóm được tích hợp.'**
  String get createStudyGroupQrHint;

  /// No description provided for @createStudyGroupSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Tạo nhóm & Chia sẻ mã QR'**
  String get createStudyGroupSubmit;

  /// No description provided for @joinStudyGroupClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng trang tham gia nhóm'**
  String get joinStudyGroupClose;

  /// No description provided for @joinStudyGroupCodeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Hoặc nhập mã mời nhóm'**
  String get joinStudyGroupCodeLabel;

  /// No description provided for @joinStudyGroupFind.
  ///
  /// In vi, this message translates to:
  /// **'Tìm'**
  String get joinStudyGroupFind;

  /// No description provided for @joinStudyGroupFound.
  ///
  /// In vi, this message translates to:
  /// **'Đã tìm thấy nhóm'**
  String get joinStudyGroupFound;

  /// No description provided for @joinStudyGroupEmptyCode.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mã mời nhóm'**
  String get joinStudyGroupEmptyCode;

  /// No description provided for @joinStudyGroupNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy nhóm với mã này'**
  String get joinStudyGroupNotFound;

  /// No description provided for @joinStudyGroupSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Tham gia nhóm ngay'**
  String get joinStudyGroupSubmit;

  /// No description provided for @joinStudyGroupGallery.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh mã QR'**
  String get joinStudyGroupGallery;

  /// No description provided for @joinStudyGroupQrPreview.
  ///
  /// In vi, this message translates to:
  /// **'Khung mã QR minh họa, chưa quét thật'**
  String get joinStudyGroupQrPreview;

  /// No description provided for @joinStudyGroupQrInstruction.
  ///
  /// In vi, this message translates to:
  /// **'Hướng camera vào mã QR của nhóm học để xem thông tin và tham gia'**
  String get joinStudyGroupQrInstruction;

  /// No description provided for @studyChatBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại nhóm học'**
  String get studyChatBack;

  /// No description provided for @studyChatSharedVocabulary.
  ///
  /// In vi, this message translates to:
  /// **'Thẻ từ vựng chia sẻ'**
  String get studyChatSharedVocabulary;

  /// No description provided for @studyChatStatus.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoạt động · Cùng học {language}'**
  String studyChatStatus(String language);

  /// No description provided for @studyChatToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get studyChatToday;

  /// No description provided for @studyChatInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Bạn học không tồn tại trong preview'**
  String get studyChatInvalid;

  /// No description provided for @studyChatAttach.
  ///
  /// In vi, this message translates to:
  /// **'Đính kèm từ vựng'**
  String get studyChatAttach;

  /// No description provided for @studyChatSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi tin nhắn'**
  String get studyChatSend;

  /// No description provided for @studyChatHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin cho {friend}...'**
  String studyChatHint(String friend);

  /// No description provided for @joinStudyGroupMembers.
  ///
  /// In vi, this message translates to:
  /// **'{count} thành viên · Nhóm {language}'**
  String joinStudyGroupMembers(int count, String language);

  /// No description provided for @studyGroupsQr.
  ///
  /// In vi, this message translates to:
  /// **'Quét mã QR'**
  String get studyGroupsQr;

  /// No description provided for @studyGroupsJoined.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào'**
  String get studyGroupsJoined;

  /// No description provided for @studyGroupsMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get studyGroupsMessage;

  /// No description provided for @studyGroupsAddFriend.
  ///
  /// In vi, this message translates to:
  /// **'Kết bạn'**
  String get studyGroupsAddFriend;

  /// No description provided for @studyGroupsJoin.
  ///
  /// In vi, this message translates to:
  /// **'Tham gia'**
  String get studyGroupsJoin;

  /// No description provided for @studyGroupsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy bạn học hoặc nhóm phù hợp'**
  String get studyGroupsEmpty;

  /// No description provided for @studyGroupsHeaderSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối bạn và nhóm cùng ngôn ngữ'**
  String get studyGroupsHeaderSubtitle;

  /// No description provided for @studyGroupsCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} nhóm'**
  String studyGroupsCount(int count);

  /// No description provided for @notificationBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get notificationBack;

  /// No description provided for @loginSessionVerified.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã được xác minh. Chức năng học tập local sẽ được kết nối ở bước tiếp theo.'**
  String get loginSessionVerified;

  /// No description provided for @loginInvalidCredentials.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc mật khẩu không đúng.'**
  String get loginInvalidCredentials;

  /// No description provided for @loginSessionUnverified.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể xác minh phiên với Backend. Kiểm tra kết nối rồi thử lại.'**
  String get loginSessionUnverified;

  /// No description provided for @loginLocalFailure.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đăng nhập lúc này. Vui lòng thử lại sau.'**
  String get loginLocalFailure;

  /// No description provided for @localSessionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã xác minh'**
  String get localSessionTitle;

  /// No description provided for @localSessionDescription.
  ///
  /// In vi, this message translates to:
  /// **'Backend đã xác minh phiên. Chức năng học tập local sẽ được kết nối ở bước tiếp theo.'**
  String get localSessionDescription;

  /// No description provided for @localSessionLogout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get localSessionLogout;

  /// No description provided for @localSessionLogoutAll.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất tất cả thiết bị'**
  String get localSessionLogoutAll;

  /// No description provided for @localReconnectTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể xác minh phiên'**
  String get localReconnectTitle;

  /// No description provided for @localReconnectDescription.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối Backend để kiểm tra phiên. Chưa có quyền truy cập dữ liệu học tập.'**
  String get localReconnectDescription;

  /// No description provided for @localReconnectRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử kết nối lại'**
  String get localReconnectRetry;

  /// No description provided for @logoutRemoteUnconfirmed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa phiên trên thiết bị. Backend chưa xác nhận thu hồi phiên.'**
  String get logoutRemoteUnconfirmed;

  /// No description provided for @notificationMarkAllRead.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu đã đọc'**
  String get notificationMarkAllRead;

  /// No description provided for @notificationInvalidLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thông báo xem trước cho ngôn ngữ này.'**
  String get notificationInvalidLanguage;

  /// No description provided for @notificationAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get notificationAll;

  /// No description provided for @notificationUnread.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc ({count})'**
  String notificationUnread(int count);

  /// No description provided for @notificationReview.
  ///
  /// In vi, this message translates to:
  /// **'Ôn tập'**
  String get notificationReview;

  /// No description provided for @notificationCommunity.
  ///
  /// In vi, this message translates to:
  /// **'Cộng đồng'**
  String get notificationCommunity;

  /// No description provided for @notificationToday.
  ///
  /// In vi, this message translates to:
  /// **'HÔM NAY'**
  String get notificationToday;

  /// No description provided for @notificationEarlier.
  ///
  /// In vi, this message translates to:
  /// **'TRƯỚC ĐÓ'**
  String get notificationEarlier;

  /// No description provided for @notificationEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không có thông báo phù hợp'**
  String get notificationEmpty;

  /// No description provided for @notificationAccept.
  ///
  /// In vi, this message translates to:
  /// **'Chấp nhận'**
  String get notificationAccept;

  /// No description provided for @notificationDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get notificationDecline;

  /// No description provided for @notificationUnreadStatus.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc'**
  String get notificationUnreadStatus;

  /// No description provided for @localLearningLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải môi trường học tập…'**
  String get localLearningLoading;

  /// No description provided for @localLearningError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể tải dữ liệu học tập từ Backend. Dữ liệu cũ đã được ẩn.'**
  String get localLearningError;

  /// No description provided for @localLearningUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả thay đổi chưa xác định. Kiểm tra lại trạng thái trước khi thao tác tiếp.'**
  String get localLearningUnknown;

  /// No description provided for @localLearningRetry.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra lại'**
  String get localLearningRetry;

  /// No description provided for @localHomeGreeting.
  ///
  /// In vi, this message translates to:
  /// **'Chào bạn!'**
  String get localHomeGreeting;

  /// No description provided for @localHomeSavedItems.
  ///
  /// In vi, this message translates to:
  /// **'Từ đã lưu'**
  String get localHomeSavedItems;

  /// No description provided for @localHomePracticedItems.
  ///
  /// In vi, this message translates to:
  /// **'Từ đã luyện'**
  String get localHomePracticedItems;

  /// No description provided for @localHomeRankPending.
  ///
  /// In vi, this message translates to:
  /// **'Giải đấu chưa khả dụng'**
  String get localHomeRankPending;

  /// No description provided for @localHomeCameraPending.
  ///
  /// In vi, this message translates to:
  /// **'AI Camera chưa khả dụng trong bản local này'**
  String get localHomeCameraPending;

  /// No description provided for @localHomeUnavailableAction.
  ///
  /// In vi, this message translates to:
  /// **'Chưa khả dụng'**
  String get localHomeUnavailableAction;

  /// No description provided for @localHomeReviewPending.
  ///
  /// In vi, this message translates to:
  /// **'Ôn tập sẽ được kết nối ở bước tiếp theo'**
  String get localHomeReviewPending;

  /// No description provided for @localHomeCommunityPending.
  ///
  /// In vi, this message translates to:
  /// **'Cộng đồng chưa khả dụng'**
  String get localHomeCommunityPending;

  /// No description provided for @localHomeGoalChange.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mục tiêu'**
  String get localHomeGoalChange;

  /// No description provided for @localHomeGoalPending.
  ///
  /// In vi, this message translates to:
  /// **'Mục tiêu mới sẽ áp dụng từ ngày học tiếp theo'**
  String get localHomeGoalPending;

  /// No description provided for @localHomeFeaturePending.
  ///
  /// In vi, this message translates to:
  /// **'Chức năng này chưa được kết nối với Backend local.'**
  String get localHomeFeaturePending;

  /// No description provided for @localSwitchAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ngôn ngữ'**
  String get localSwitchAdd;

  /// No description provided for @localSwitchConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển môi trường'**
  String get localSwitchConfirm;

  /// No description provided for @localSwitchSummary.
  ///
  /// In vi, this message translates to:
  /// **'{saved} từ đã lưu · Chuỗi {streak} ngày'**
  String localSwitchSummary(int saved, int streak);

  /// No description provided for @localChooseZoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận múi giờ học tập'**
  String get localChooseZoneTitle;

  /// No description provided for @localChooseZoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhập múi giờ IANA bạn muốn dùng cho ngày học. Backend sẽ dùng múi giờ này cho tất cả môi trường; thay đổi sau cần thao tác riêng.'**
  String get localChooseZoneBody;

  /// No description provided for @localChooseZoneLabel.
  ///
  /// In vi, this message translates to:
  /// **'Múi giờ IANA (ví dụ Asia/Ho_Chi_Minh)'**
  String get localChooseZoneLabel;

  /// No description provided for @localChooseZoneInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Nhập múi giờ theo dạng Khu_vực/Thành_phố.'**
  String get localChooseZoneInvalid;

  /// No description provided for @localChooseZoneConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận và tạo'**
  String get localChooseZoneConfirm;

  /// No description provided for @localChooseExisting.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ này đã có môi trường học tập.'**
  String get localChooseExisting;

  /// No description provided for @localChooseCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get localChooseCancel;

  /// No description provided for @localLibrarySort.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp từ vựng'**
  String get localLibrarySort;

  /// No description provided for @localLibraryNewest.
  ///
  /// In vi, this message translates to:
  /// **'Mới nhất'**
  String get localLibraryNewest;

  /// No description provided for @localLibraryOldest.
  ///
  /// In vi, this message translates to:
  /// **'Cũ nhất'**
  String get localLibraryOldest;

  /// No description provided for @localLibraryCreateCollection.
  ///
  /// In vi, this message translates to:
  /// **'Tạo bộ sưu tập'**
  String get localLibraryCreateCollection;

  /// No description provided for @localLibraryRenameCollection.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên bộ sưu tập'**
  String get localLibraryRenameCollection;

  /// No description provided for @localLibraryCollectionName.
  ///
  /// In vi, this message translates to:
  /// **'Tên bộ sưu tập'**
  String get localLibraryCollectionName;

  /// No description provided for @localLibrarySave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get localLibrarySave;

  /// No description provided for @localDeleteCollection.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ sưu tập'**
  String get localDeleteCollection;

  /// No description provided for @localDeleteVocabulary.
  ///
  /// In vi, this message translates to:
  /// **'Xóa từ vựng'**
  String get localDeleteVocabulary;

  /// No description provided for @localDeleteCollectionConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ sưu tập này? Từ vựng bên trong vẫn được giữ.'**
  String get localDeleteCollectionConfirm;

  /// No description provided for @localDeleteVocabularyConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa từ vựng này? Nội dung và liên kết hiện tại sẽ bị xóa.'**
  String get localDeleteVocabularyConfirm;

  /// No description provided for @localDeleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận xóa'**
  String get localDeleteConfirm;

  /// No description provided for @localDeleteEnvironment.
  ///
  /// In vi, this message translates to:
  /// **'Xóa môi trường học'**
  String get localDeleteEnvironment;

  /// No description provided for @localDeleteEnvironmentConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa môi trường học này cùng dữ liệu học tập của nó?'**
  String get localDeleteEnvironmentConfirm;

  /// No description provided for @localDeletePassword.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mật khẩu để xác nhận'**
  String get localDeletePassword;

  /// No description provided for @localDeleteEnvironmentPending.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu xóa đã được chấp nhận; đang dọn dữ liệu còn lại.'**
  String get localDeleteEnvironmentPending;

  /// No description provided for @localDeleteEnvironmentOverdue.
  ///
  /// In vi, this message translates to:
  /// **'Việc dọn dữ liệu đã quá hạn; chưa thể xác nhận hoàn tất.'**
  String get localDeleteEnvironmentOverdue;

  /// No description provided for @localDeleteEnvironmentComplete.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu xóa đã hoàn tất trong hệ thống active.'**
  String get localDeleteEnvironmentComplete;

  /// No description provided for @localDeleteEnvironmentReplacement.
  ///
  /// In vi, this message translates to:
  /// **'Chọn môi trường học thay thế'**
  String get localDeleteEnvironmentReplacement;

  /// No description provided for @localDeleteUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả xóa chưa xác định. Vui lòng tải lại trạng thái trước khi thao tác tiếp.'**
  String get localDeleteUnknown;

  /// No description provided for @localDeleteFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xác nhận xóa. Vui lòng kiểm tra phiên, phiên bản và kết nối Backend.'**
  String get localDeleteFailed;

  /// No description provided for @localLibraryLoadMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get localLibraryLoadMore;

  /// No description provided for @localLibraryLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải từ vựng'**
  String get localLibraryLoadError;

  /// No description provided for @localVocabularyDetailTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết từ vựng'**
  String get localVocabularyDetailTitle;

  /// No description provided for @localVocabularyNoCollections.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có bộ sưu tập.'**
  String get localVocabularyNoCollections;

  /// No description provided for @localVocabularyAddCollection.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào bộ'**
  String get localVocabularyAddCollection;

  /// No description provided for @localVocabularyRemoveCollection.
  ///
  /// In vi, this message translates to:
  /// **'Loại khỏi bộ'**
  String get localVocabularyRemoveCollection;

  /// No description provided for @savedEditTerm.
  ///
  /// In vi, this message translates to:
  /// **'Từ vựng'**
  String get savedEditTerm;

  /// No description provided for @savedEditMeaning.
  ///
  /// In vi, this message translates to:
  /// **'Nghĩa tiếng Việt'**
  String get savedEditMeaning;

  /// No description provided for @savedEditExample.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ'**
  String get savedEditExample;

  /// No description provided for @savedEditExampleVi.
  ///
  /// In vi, this message translates to:
  /// **'Dịch ví dụ'**
  String get savedEditExampleVi;

  /// No description provided for @savedEditCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get savedEditCancel;

  /// No description provided for @savedEditInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Điền đầy đủ nội dung hợp lệ trước khi lưu.'**
  String get savedEditInvalid;

  /// No description provided for @savedEditDuplicateBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Từ bị trùng. Chưa thể rà soát bản trùng trong bản local này; dữ liệu chưa được thay đổi.'**
  String get savedEditDuplicateBlocked;

  /// No description provided for @studyHistoryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử học tập'**
  String get studyHistoryTitle;

  /// No description provided for @studyHistoryEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có kết quả học tập.'**
  String get studyHistoryEmpty;

  /// No description provided for @studyHistoryRedacted.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung đã xóa'**
  String get studyHistoryRedacted;

  /// No description provided for @studyHistoryItem.
  ///
  /// In vi, this message translates to:
  /// **'Một mục đã học'**
  String get studyHistoryItem;

  /// No description provided for @studyHistoryPositive.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhớ'**
  String get studyHistoryPositive;

  /// No description provided for @studyHistoryNegative.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhớ'**
  String get studyHistoryNegative;

  /// No description provided for @studyHistoryLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải lịch sử học tập.'**
  String get studyHistoryLoadError;

  /// No description provided for @localQuizReady.
  ///
  /// In vi, this message translates to:
  /// **'Sẵn sàng'**
  String get localQuizReady;

  /// No description provided for @localQuizCorrectAnswer.
  ///
  /// In vi, this message translates to:
  /// **'Đáp án đúng: {answer}'**
  String localQuizCorrectAnswer(String answer);

  /// No description provided for @localQuizCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn thành {count} câu hỏi.'**
  String localQuizCompleted(int count);

  /// No description provided for @localQuizCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy phiên học'**
  String get localQuizCancel;

  /// No description provided for @localQuizCancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Hủy phiên hiện tại? Kết quả đã được Backend chấp nhận vẫn được giữ.'**
  String get localQuizCancelConfirm;

  /// No description provided for @localQuizKeep.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục học'**
  String get localQuizKeep;

  /// No description provided for @localQuizInvalidQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Câu hỏi không còn hợp lệ.'**
  String get localQuizInvalidQuestion;

  /// No description provided for @localLibraryErrorInvalidResponse.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi không hợp lệ. Vui lòng tải lại dữ liệu.'**
  String get localLibraryErrorInvalidResponse;

  /// No description provided for @localLibraryErrorUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả chưa xác định. Tải lại dữ liệu trước khi thao tác tiếp.'**
  String get localLibraryErrorUnknown;

  /// No description provided for @localLibraryErrorContext.
  ///
  /// In vi, this message translates to:
  /// **'Môi trường học đã thay đổi. Vui lòng tải lại.'**
  String get localLibraryErrorContext;

  /// No description provided for @localLibraryErrorVersion.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu đã đổi phiên bản. Vui lòng tải lại trước khi sửa.'**
  String get localLibraryErrorVersion;

  /// No description provided for @localLibraryErrorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối mạng đến Backend local. Vui lòng thử lại.'**
  String get localLibraryErrorNetwork;

  /// No description provided for @localLibraryErrorInput.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu nhập không hợp lệ. Vui lòng kiểm tra lại.'**
  String get localLibraryErrorInput;

  /// No description provided for @localLibraryErrorAccess.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không có quyền truy cập dữ liệu này.'**
  String get localLibraryErrorAccess;

  /// No description provided for @localLibraryErrorGeneral.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác chưa hoàn tất. Tải lại dữ liệu để kiểm tra.'**
  String get localLibraryErrorGeneral;

  /// No description provided for @localStudyEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thẻ học phù hợp trong môi trường này.'**
  String get localStudyEmpty;

  /// No description provided for @localPronunciationConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo phát âm mẫu local?'**
  String get localPronunciationConfirmTitle;

  /// No description provided for @localPronunciationConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Backend local sẽ thử tạo phát âm cho từ này bằng fixture đã được cho phép. Không gửi dữ liệu lên Cloud. Nếu chưa có fixture, sẽ không có âm thanh để phát.'**
  String get localPronunciationConfirmBody;

  /// No description provided for @localPronunciationConfirmAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get localPronunciationConfirmAction;

  /// No description provided for @localStudyCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn thành {count} thẻ học.'**
  String localStudyCompleted(int count);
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
