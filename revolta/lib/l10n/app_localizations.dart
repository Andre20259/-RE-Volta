import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// No description provided for @euros.
  ///
  /// In en, this message translates to:
  /// **'€{amount}'**
  String euros(String amount);

  /// No description provided for @scanNext.
  ///
  /// In en, this message translates to:
  /// **'Scan next'**
  String get scanNext;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found'**
  String get productNotFound;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'My Volta wallet'**
  String get walletTitle;

  /// No description provided for @walletBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Volta deposits you can get back'**
  String get walletBalanceLabel;

  /// No description provided for @walletContainersEach.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 container} other{{count} containers}} · {deposit} each'**
  String walletContainersEach(int count, String deposit);

  /// No description provided for @walletReturnedAllTime.
  ///
  /// In en, this message translates to:
  /// **'{amount} returned all time'**
  String walletReturnedAllTime(String amount);

  /// No description provided for @walletReturnedButton.
  ///
  /// In en, this message translates to:
  /// **'I returned them'**
  String get walletReturnedButton;

  /// No description provided for @walletLastScanned.
  ///
  /// In en, this message translates to:
  /// **'LAST SCANNED'**
  String get walletLastScanned;

  /// No description provided for @walletEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing scanned yet. Scan your first bottle or can to start.'**
  String get walletEmpty;

  /// No description provided for @walletHistoryButton.
  ///
  /// In en, this message translates to:
  /// **'History and statistics'**
  String get walletHistoryButton;

  /// No description provided for @walletScanButton.
  ///
  /// In en, this message translates to:
  /// **'Scan a container'**
  String get walletScanButton;

  /// No description provided for @removeTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this container?'**
  String get removeTitle;

  /// No description provided for @removeBody.
  ///
  /// In en, this message translates to:
  /// **'{name} (+{amount}) comes off your wallet. Do this if it got damaged or lost and a Volta machine won\'t take it.'**
  String removeBody(String name, String amount);

  /// No description provided for @removeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get removeKeep;

  /// No description provided for @removeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeConfirm;

  /// No description provided for @returnedTitle.
  ///
  /// In en, this message translates to:
  /// **'Returned your containers?'**
  String get returnedTitle;

  /// No description provided for @returnedBody.
  ///
  /// In en, this message translates to:
  /// **'Only once a Volta machine has taken them. Your {balance} moves to \"returned all time\" and your wallet starts again at {zero}. The containers stay in your history.'**
  String returnedBody(String balance, String zero);

  /// No description provided for @returnedNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get returnedNotYet;

  /// No description provided for @returnedYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, I returned them'**
  String get returnedYes;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing scanned yet. Your containers stay here after you return them.'**
  String get historyEmpty;

  /// No description provided for @historySummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 container} other{{count} containers}} scanned · {amount} in deposits'**
  String historySummary(int count, String amount);

  /// No description provided for @historyContainers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 container} other{{count} containers}}'**
  String historyContainers(int count);

  /// No description provided for @historyMostConsumed.
  ///
  /// In en, this message translates to:
  /// **'MOST CONSUMED'**
  String get historyMostConsumed;

  /// Screen readers: first place on the most-consumed podium.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get historyGold;

  /// No description provided for @historySilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get historySilver;

  /// No description provided for @historyBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get historyBronze;

  /// No description provided for @historyAllScans.
  ///
  /// In en, this message translates to:
  /// **'ALL SCANS'**
  String get historyAllScans;

  /// No description provided for @historyAtHome.
  ///
  /// In en, this message translates to:
  /// **'at home'**
  String get historyAtHome;

  /// No description provided for @historyReturned.
  ///
  /// In en, this message translates to:
  /// **'returned'**
  String get historyReturned;

  /// No description provided for @resultVoltaTitle.
  ///
  /// In en, this message translates to:
  /// **'Volta container'**
  String get resultVoltaTitle;

  /// No description provided for @resultAdded.
  ///
  /// In en, this message translates to:
  /// **'added to your wallet · now {balance}'**
  String resultAdded(String balance);

  /// No description provided for @resultTipLead.
  ///
  /// In en, this message translates to:
  /// **'Tip:'**
  String get resultTipLead;

  /// No description provided for @resultTip.
  ///
  /// In en, this message translates to:
  /// **'return it whole, with the cap on and the barcode readable.'**
  String get resultTip;

  /// No description provided for @resultNotVoltaTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a Volta container'**
  String get resultNotVoltaTitle;

  /// No description provided for @resultNothingAdded.
  ///
  /// In en, this message translates to:
  /// **'Nothing added to your wallet'**
  String get resultNothingAdded;

  /// No description provided for @resultWhyLead.
  ///
  /// In en, this message translates to:
  /// **'Why:'**
  String get resultWhyLead;

  /// No description provided for @resultUnknownProduct.
  ///
  /// In en, this message translates to:
  /// **'Unknown product'**
  String get resultUnknownProduct;

  /// No description provided for @resultInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t a valid barcode number. Check it and try again.'**
  String get resultInvalidCode;

  /// No description provided for @resultUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get resultUndo;

  /// No description provided for @resultBackToWallet.
  ///
  /// In en, this message translates to:
  /// **'Back to wallet'**
  String get resultBackToWallet;

  /// No description provided for @reasonCarton.
  ///
  /// In en, this message translates to:
  /// **'Volta only takes bottles and cans, not cartons.'**
  String get reasonCarton;

  /// No description provided for @reasonNoSymbol.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t show the Volta symbol, so Volta machines won\'t take it.'**
  String get reasonNoSymbol;

  /// No description provided for @reasonGeneral.
  ///
  /// In en, this message translates to:
  /// **'Volta only covers plastic bottles and metal cans up to 3 L.'**
  String get reasonGeneral;

  /// No description provided for @scannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a bottle or can'**
  String get scannerTitle;

  /// No description provided for @scannerFlashOn.
  ///
  /// In en, this message translates to:
  /// **'Turn flash on'**
  String get scannerFlashOn;

  /// No description provided for @scannerFlashOff.
  ///
  /// In en, this message translates to:
  /// **'Turn flash off'**
  String get scannerFlashOff;

  /// No description provided for @scannerCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Type the code instead.'**
  String get scannerCameraUnavailable;

  /// No description provided for @scannerHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the barcode'**
  String get scannerHint;

  /// No description provided for @scannerTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Type the code instead'**
  String get scannerTypeCode;

  /// No description provided for @manualTitle.
  ///
  /// In en, this message translates to:
  /// **'Type the barcode number'**
  String get manualTitle;

  /// No description provided for @manualSubtitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s the number printed under the bars.'**
  String get manualSubtitle;

  /// No description provided for @manualHint.
  ///
  /// In en, this message translates to:
  /// **'13-digit number'**
  String get manualHint;

  /// No description provided for @manualCheck.
  ///
  /// In en, this message translates to:
  /// **'Check code'**
  String get manualCheck;

  /// No description provided for @formIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what it is. Your answers are shared with everyone using the app, so nobody has to add it again.'**
  String get formIntro;

  /// No description provided for @formPrefilled.
  ///
  /// In en, this message translates to:
  /// **'Filled in from Open Food Facts. Check it before adding.'**
  String get formPrefilled;

  /// No description provided for @formName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get formName;

  /// No description provided for @formNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the name'**
  String get formNameEmpty;

  /// No description provided for @formNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use a shorter name'**
  String get formNameTooLong;

  /// No description provided for @formCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity (litres)'**
  String get formCapacity;

  /// No description provided for @formCapacityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter litres, e.g. 0.33'**
  String get formCapacityInvalid;

  /// No description provided for @formType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get formType;

  /// No description provided for @formMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get formMaterial;

  /// No description provided for @formVoltaSymbol.
  ///
  /// In en, this message translates to:
  /// **'Does it show the Volta symbol?'**
  String get formVoltaSymbol;

  /// No description provided for @formChooseOne.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get formChooseOne;

  /// No description provided for @formAdd.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get formAdd;

  /// No description provided for @typeCan.
  ///
  /// In en, this message translates to:
  /// **'Can'**
  String get typeCan;

  /// No description provided for @typeCarton.
  ///
  /// In en, this message translates to:
  /// **'Carton'**
  String get typeCarton;

  /// No description provided for @typeBottle.
  ///
  /// In en, this message translates to:
  /// **'Bottle'**
  String get typeBottle;

  /// No description provided for @materialPlastic.
  ///
  /// In en, this message translates to:
  /// **'Plastic'**
  String get materialPlastic;

  /// No description provided for @materialMetal.
  ///
  /// In en, this message translates to:
  /// **'Metal'**
  String get materialMetal;

  /// No description provided for @materialGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get materialGlass;

  /// No description provided for @materialOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get materialOther;

  /// No description provided for @materialPlasticShort.
  ///
  /// In en, this message translates to:
  /// **'plastic'**
  String get materialPlasticShort;

  /// No description provided for @materialMetalShort.
  ///
  /// In en, this message translates to:
  /// **'can'**
  String get materialMetalShort;

  /// No description provided for @materialGlassShort.
  ///
  /// In en, this message translates to:
  /// **'glass'**
  String get materialGlassShort;

  /// No description provided for @materialOtherShort.
  ///
  /// In en, this message translates to:
  /// **'other'**
  String get materialOtherShort;

  /// No description provided for @scanTimeToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String scanTimeToday(String time);

  /// No description provided for @scanTimeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get scanTimeYesterday;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'LANGUAGE'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'THEME'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get settingsThemeSystem;

  /// No description provided for @settingsLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsLight;

  /// No description provided for @settingsDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsDark;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get settingsAccount;

  /// No description provided for @accountExplain.
  ///
  /// In en, this message translates to:
  /// **'Optional. Sign in to back up your wallet, history and settings and get them back on another phone.'**
  String get accountExplain;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get accountSignIn;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Your wallet, history and settings are backed up to this account.'**
  String get accountSignedIn;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out. Your data stays on this phone.'**
  String get accountSignedOut;

  /// No description provided for @accountUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn\'t set up in this version of the app.'**
  String get accountUnavailable;

  /// No description provided for @accountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Check your internet connection and try again.'**
  String get accountFailed;

  /// No description provided for @accountChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Which wallet do you want to keep?'**
  String get accountChooseTitle;

  /// No description provided for @accountChooseBody.
  ///
  /// In en, this message translates to:
  /// **'This phone and your account have different wallets. The one you keep replaces the other, with its history and settings.'**
  String get accountChooseBody;

  /// No description provided for @accountChooseAccount.
  ///
  /// In en, this message translates to:
  /// **'Account: {balance} at home · {returned} returned'**
  String accountChooseAccount(String balance, String returned);

  /// No description provided for @accountChoosePhone.
  ///
  /// In en, this message translates to:
  /// **'This phone: {balance} at home · {returned} returned'**
  String accountChoosePhone(String balance, String returned);

  /// No description provided for @accountUseAccount.
  ///
  /// In en, this message translates to:
  /// **'Use my account\'s wallet'**
  String get accountUseAccount;

  /// No description provided for @accountKeepPhone.
  ///
  /// In en, this message translates to:
  /// **'Keep this phone\'s wallet'**
  String get accountKeepPhone;

  /// No description provided for @settingsHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How the app works'**
  String get settingsHowItWorks;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tourDone;

  /// No description provided for @tourBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Money waiting at home'**
  String get tourBalanceTitle;

  /// No description provided for @tourBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Each Volta bottle or can you scan adds its {deposit} deposit here. You get it back when a Volta machine takes the container.'**
  String tourBalanceBody(String deposit);

  /// No description provided for @tourLastScannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Last scanned'**
  String get tourLastScannedTitle;

  /// No description provided for @tourLastScannedBody.
  ///
  /// In en, this message translates to:
  /// **'The containers you scanned and haven\'t returned yet are listed here.'**
  String get tourLastScannedBody;

  /// No description provided for @tourScanBody.
  ///
  /// In en, this message translates to:
  /// **'Opens the camera to read the barcode of a bottle or can and tell you if it\'s Volta.'**
  String get tourScanBody;

  /// No description provided for @tourSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Language, light or dark theme, an optional Google backup, and this guide again.'**
  String get tourSettingsBody;

  /// No description provided for @tourRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Damaged or lost?'**
  String get tourRemoveTitle;

  /// No description provided for @tourRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe a container left, or long-press it, to take it off your wallet.'**
  String get tourRemoveBody;

  /// No description provided for @tourReturnedBody.
  ///
  /// In en, this message translates to:
  /// **'Tap this once a Volta machine has taken your containers. The balance moves to your all-time returned total.'**
  String get tourReturnedBody;

  /// No description provided for @tourHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Every container you\'ve scanned, returned or not, and the drinks you have most.'**
  String get tourHistoryBody;

  /// No description provided for @tourFrameTitle.
  ///
  /// In en, this message translates to:
  /// **'Line up the barcode'**
  String get tourFrameTitle;

  /// No description provided for @tourFrameBody.
  ///
  /// In en, this message translates to:
  /// **'Hold the bars inside the frame. They\'re read on their own, with no button to press.'**
  String get tourFrameBody;

  /// No description provided for @tourTypeCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Won\'t read? Type the number printed under the bars.'**
  String get tourTypeCodeBody;

  /// No description provided for @tourFlashTitle.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get tourFlashTitle;

  /// No description provided for @tourFlashBody.
  ///
  /// In en, this message translates to:
  /// **'Too dark to read the barcode? Turn the flash on here.'**
  String get tourFlashBody;

  /// No description provided for @tourAddedTitle.
  ///
  /// In en, this message translates to:
  /// **'Added to your wallet'**
  String get tourAddedTitle;

  /// No description provided for @tourAddedBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s a Volta container, so its deposit is already in your wallet.'**
  String get tourAddedBody;

  /// No description provided for @tourUndoBody.
  ///
  /// In en, this message translates to:
  /// **'Scanned it by mistake? Undo takes it back out of your wallet.'**
  String get tourUndoBody;

  /// No description provided for @tourBackBody.
  ///
  /// In en, this message translates to:
  /// **'Keeps it in your wallet and takes you back there.'**
  String get tourBackBody;

  /// No description provided for @tourWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why not?'**
  String get tourWhyTitle;

  /// No description provided for @tourWhyBody.
  ///
  /// In en, this message translates to:
  /// **'This says why it doesn\'t count. Nothing was added to your wallet.'**
  String get tourWhyBody;

  /// No description provided for @tourPrefilledTitle.
  ///
  /// In en, this message translates to:
  /// **'Filled in for you'**
  String get tourPrefilledTitle;

  /// No description provided for @tourPrefilledBody.
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts filled in what it knows about this product. Check each answer.'**
  String get tourPrefilledBody;

  /// No description provided for @tourSymbolBody.
  ///
  /// In en, this message translates to:
  /// **'Look for it on the label. Without the symbol, it isn\'t Volta.'**
  String get tourSymbolBody;

  /// No description provided for @tourAddBody.
  ///
  /// In en, this message translates to:
  /// **'Shares it with everyone using the app, then tells you if it\'s Volta.'**
  String get tourAddBody;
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
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
