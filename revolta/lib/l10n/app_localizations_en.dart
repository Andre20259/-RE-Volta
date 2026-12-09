// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String euros(String amount) {
    return '€$amount';
  }

  @override
  String get scanNext => 'Scan next';

  @override
  String get productNotFound => 'Product not found';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get walletTitle => 'My Volta wallet';

  @override
  String get walletBalanceLabel => 'Volta deposits you can get back';

  @override
  String walletContainersEach(int count, String deposit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count containers',
      one: '1 container',
    );
    return '$_temp0 · $deposit each';
  }

  @override
  String walletReturnedAllTime(String amount) {
    return '$amount returned all time';
  }

  @override
  String get walletReturnedButton => 'I returned them';

  @override
  String get walletLastScanned => 'LAST SCANNED';

  @override
  String get walletEmpty =>
      'Nothing scanned yet. Scan your first bottle or can to start.';

  @override
  String get walletHistoryButton => 'History and statistics';

  @override
  String get walletScanButton => 'Scan a container';

  @override
  String get removeTitle => 'Remove this container?';

  @override
  String removeBody(String name, String amount) {
    return '$name (+$amount) comes off your wallet. Do this if it got damaged or lost and a Volta machine won\'t take it.';
  }

  @override
  String get removeKeep => 'Keep';

  @override
  String get removeConfirm => 'Remove';

  @override
  String get returnedTitle => 'Returned your containers?';

  @override
  String returnedBody(String balance, String zero) {
    return 'Only once a Volta machine has taken them. Your $balance moves to \"returned all time\" and your wallet starts again at $zero. The containers stay in your history.';
  }

  @override
  String get returnedNotYet => 'Not yet';

  @override
  String get returnedYes => 'Yes, I returned them';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmpty =>
      'Nothing scanned yet. Your containers stay here after you return them.';

  @override
  String historySummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count containers',
      one: '1 container',
    );
    return '$_temp0 scanned · $amount in deposits';
  }

  @override
  String historyContainers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count containers',
      one: '1 container',
    );
    return '$_temp0';
  }

  @override
  String get historyMostConsumed => 'MOST CONSUMED';

  @override
  String get historyGold => 'Gold';

  @override
  String get historySilver => 'Silver';

  @override
  String get historyBronze => 'Bronze';

  @override
  String get historyAllScans => 'ALL SCANS';

  @override
  String get historyAtHome => 'at home';

  @override
  String get historyReturned => 'returned';

  @override
  String get resultVoltaTitle => 'Volta container';

  @override
  String resultAdded(String balance) {
    return 'added to your wallet · now $balance';
  }

  @override
  String get resultTipLead => 'Tip:';

  @override
  String get resultTip =>
      'return it whole, with the cap on and the barcode readable.';

  @override
  String get resultNotVoltaTitle => 'Not a Volta container';

  @override
  String get resultNothingAdded => 'Nothing added to your wallet';

  @override
  String get resultWhyLead => 'Why:';

  @override
  String get resultUnknownProduct => 'Unknown product';

  @override
  String get resultInvalidCode =>
      'That isn\'t a valid barcode number. Check it and try again.';

  @override
  String get resultUndo => 'Undo';

  @override
  String get resultBackToWallet => 'Back to wallet';

  @override
  String get reasonCarton => 'Volta only takes bottles and cans, not cartons.';

  @override
  String get reasonNoSymbol =>
      'It doesn\'t show the Volta symbol, so Volta machines won\'t take it.';

  @override
  String get reasonGeneral =>
      'Volta only covers plastic bottles and metal cans up to 3 L.';

  @override
  String get scannerTitle => 'Scan a bottle or can';

  @override
  String get scannerFlashOn => 'Turn flash on';

  @override
  String get scannerFlashOff => 'Turn flash off';

  @override
  String get scannerCameraUnavailable =>
      'Camera unavailable. Type the code instead.';

  @override
  String get scannerHint => 'Point the camera at the barcode';

  @override
  String get scannerTypeCode => 'Type the code instead';

  @override
  String get manualTitle => 'Type the barcode number';

  @override
  String get manualSubtitle => 'It\'s the number printed under the bars.';

  @override
  String get manualHint => '13-digit number';

  @override
  String get manualCheck => 'Check code';

  @override
  String get formIntro =>
      'Tell us what it is. Your answers are shared with everyone using the app, so nobody has to add it again.';

  @override
  String get formPrefilled =>
      'Filled in from Open Food Facts. Check it before adding.';

  @override
  String get formName => 'Name';

  @override
  String get formNameEmpty => 'Enter the name';

  @override
  String get formNameTooLong => 'Use a shorter name';

  @override
  String get formCapacity => 'Capacity (litres)';

  @override
  String get formCapacityInvalid => 'Enter litres, e.g. 0.33';

  @override
  String get formType => 'Type';

  @override
  String get formMaterial => 'Material';

  @override
  String get formVoltaSymbol => 'Does it show the Volta symbol?';

  @override
  String get formChooseOne => 'Choose one';

  @override
  String get formAdd => 'Add product';

  @override
  String get typeCan => 'Can';

  @override
  String get typeCarton => 'Carton';

  @override
  String get typeBottle => 'Bottle';

  @override
  String get materialPlastic => 'Plastic';

  @override
  String get materialMetal => 'Metal';

  @override
  String get materialGlass => 'Glass';

  @override
  String get materialOther => 'Other';

  @override
  String get materialPlasticShort => 'plastic';

  @override
  String get materialMetalShort => 'can';

  @override
  String get materialGlassShort => 'glass';

  @override
  String get materialOtherShort => 'other';

  @override
  String scanTimeToday(String time) {
    return 'Today, $time';
  }

  @override
  String get scanTimeYesterday => 'Yesterday';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'LANGUAGE';

  @override
  String get settingsLanguageSystem => 'Phone language';

  @override
  String get settingsTheme => 'THEME';

  @override
  String get settingsThemeSystem => 'Same as phone';

  @override
  String get settingsLight => 'Light';

  @override
  String get settingsDark => 'Dark';

  @override
  String get settingsAccount => 'ACCOUNT';

  @override
  String get accountExplain =>
      'Optional. Sign in to back up your wallet, history and settings and get them back on another phone.';

  @override
  String get accountSignIn => 'Sign in with Google';

  @override
  String get accountSignedIn =>
      'Your wallet, history and settings are backed up to this account.';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignedOut => 'Signed out. Your data stays on this phone.';

  @override
  String get accountUnavailable =>
      'Sign-in isn\'t set up in this version of the app.';

  @override
  String get accountFailed =>
      'Couldn\'t sign in. Check your internet connection and try again.';

  @override
  String get accountChooseTitle => 'Which wallet do you want to keep?';

  @override
  String get accountChooseBody =>
      'This phone and your account have different wallets. The one you keep replaces the other, with its history and settings.';

  @override
  String accountChooseAccount(String balance, String returned) {
    return 'Account: $balance at home · $returned returned';
  }

  @override
  String accountChoosePhone(String balance, String returned) {
    return 'This phone: $balance at home · $returned returned';
  }

  @override
  String get accountUseAccount => 'Use my account\'s wallet';

  @override
  String get accountKeepPhone => 'Keep this phone\'s wallet';

  @override
  String get settingsHowItWorks => 'How the app works';

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourDone => 'Done';

  @override
  String get tourBalanceTitle => 'Money waiting at home';

  @override
  String tourBalanceBody(String deposit) {
    return 'Each Volta bottle or can you scan adds its $deposit deposit here. You get it back when a Volta machine takes the container.';
  }

  @override
  String get tourLastScannedTitle => 'Last scanned';

  @override
  String get tourLastScannedBody =>
      'The containers you scanned and haven\'t returned yet are listed here.';

  @override
  String get tourScanBody =>
      'Opens the camera to read the barcode of a bottle or can and tell you if it\'s Volta.';

  @override
  String get tourSettingsBody =>
      'Language, light or dark theme, an optional Google backup, and this guide again.';

  @override
  String get tourRemoveTitle => 'Damaged or lost?';

  @override
  String get tourRemoveBody =>
      'Swipe a container left, or long-press it, to take it off your wallet.';

  @override
  String get tourReturnedBody =>
      'Tap this once a Volta machine has taken your containers. The balance moves to your all-time returned total.';

  @override
  String get tourHistoryBody =>
      'Every container you\'ve scanned, returned or not, and the drinks you have most.';

  @override
  String get tourFrameTitle => 'Line up the barcode';

  @override
  String get tourFrameBody =>
      'Hold the bars inside the frame. They\'re read on their own, with no button to press.';

  @override
  String get tourTypeCodeBody =>
      'Won\'t read? Type the number printed under the bars.';

  @override
  String get tourFlashTitle => 'Flash';

  @override
  String get tourFlashBody =>
      'Too dark to read the barcode? Turn the flash on here.';

  @override
  String get tourAddedTitle => 'Added to your wallet';

  @override
  String get tourAddedBody =>
      'It\'s a Volta container, so its deposit is already in your wallet.';

  @override
  String get tourUndoBody =>
      'Scanned it by mistake? Undo takes it back out of your wallet.';

  @override
  String get tourBackBody =>
      'Keeps it in your wallet and takes you back there.';

  @override
  String get tourWhyTitle => 'Why not?';

  @override
  String get tourWhyBody =>
      'This says why it doesn\'t count. Nothing was added to your wallet.';

  @override
  String get tourPrefilledTitle => 'Filled in for you';

  @override
  String get tourPrefilledBody =>
      'Open Food Facts filled in what it knows about this product. Check each answer.';

  @override
  String get tourSymbolBody =>
      'Look for it on the label. Without the symbol, it isn\'t Volta.';

  @override
  String get tourAddBody =>
      'Shares it with everyone using the app, then tells you if it\'s Volta.';
}
