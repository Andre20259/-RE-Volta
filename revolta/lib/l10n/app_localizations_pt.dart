// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String euros(String amount) {
    return '$amount €';
  }

  @override
  String get scanNext => 'Ler a próxima';

  @override
  String get productNotFound => 'Produto não encontrado';

  @override
  String get yes => 'Sim';

  @override
  String get no => 'Não';

  @override
  String get walletTitle => 'A minha carteira Volta';

  @override
  String get walletBalanceLabel => 'Depósitos Volta que podes recuperar';

  @override
  String walletContainersEach(int count, String deposit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count embalagens',
      one: '1 embalagem',
      zero: '0 embalagens',
    );
    return '$_temp0 · $deposit cada';
  }

  @override
  String walletReturnedAllTime(String amount) {
    return '$amount devolvidos no total';
  }

  @override
  String get walletReturnedButton => 'Já as devolvi';

  @override
  String get walletLastScanned => 'ÚLTIMAS LEITURAS';

  @override
  String get walletEmpty =>
      'Ainda não leste nada. Lê o código da tua primeira garrafa ou lata para começar.';

  @override
  String get walletHistoryButton => 'Histórico e estatísticas';

  @override
  String get walletScanButton => 'Ler uma embalagem';

  @override
  String get removeTitle => 'Remover esta embalagem?';

  @override
  String removeBody(String name, String amount) {
    return '$name (+$amount) sai da tua carteira. Faz isto se ficou estragada ou se a perdeste e uma máquina Volta não a vai aceitar.';
  }

  @override
  String get removeKeep => 'Manter';

  @override
  String get removeConfirm => 'Remover';

  @override
  String get returnedTitle => 'Devolveste as embalagens?';

  @override
  String returnedBody(String balance, String zero) {
    return 'Só depois de uma máquina Volta as aceitar. Os teus $balance passam para \"devolvidos no total\" e a carteira recomeça em $zero. As embalagens ficam no teu histórico.';
  }

  @override
  String get returnedNotYet => 'Ainda não';

  @override
  String get returnedYes => 'Sim, já as devolvi';

  @override
  String get historyTitle => 'Histórico';

  @override
  String get historyEmpty =>
      'Ainda não leste nada. As tuas embalagens ficam aqui depois de as devolveres.';

  @override
  String historySummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count embalagens lidas',
      one: '1 embalagem lida',
      zero: '0 embalagens lidas',
    );
    return '$_temp0 · $amount em depósitos';
  }

  @override
  String historyContainers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count embalagens',
      one: '1 embalagem',
      zero: '0 embalagens',
    );
    return '$_temp0';
  }

  @override
  String get historyMostConsumed => 'MAIS CONSUMIDOS';

  @override
  String get historyAllScans => 'TODAS AS LEITURAS';

  @override
  String get historyAtHome => 'em casa';

  @override
  String get historyReturned => 'devolvida';

  @override
  String get resultVoltaTitle => 'Embalagem Volta';

  @override
  String resultAdded(String balance) {
    return 'adicionados à tua carteira · agora $balance';
  }

  @override
  String get resultTipLead => 'Dica:';

  @override
  String get resultTip =>
      'devolve-a inteira, com a tampa posta e o código de barras legível.';

  @override
  String get resultNotVoltaTitle => 'Não é uma embalagem Volta';

  @override
  String get resultNothingAdded => 'Nada foi adicionado à tua carteira';

  @override
  String get resultWhyLead => 'Porquê:';

  @override
  String get resultUnknownProduct => 'Produto desconhecido';

  @override
  String get resultInvalidCode =>
      'Esse número não é um código de barras válido. Verifica-o e tenta de novo.';

  @override
  String get resultUndo => 'Anular';

  @override
  String get resultBackToWallet => 'Voltar à carteira';

  @override
  String get reasonCarton => 'A Volta só aceita garrafas e latas, não pacotes.';

  @override
  String get reasonNoSymbol =>
      'Não tem o símbolo Volta, por isso as máquinas Volta não a aceitam.';

  @override
  String get reasonGeneral =>
      'A Volta só abrange garrafas de plástico e latas de metal até 3 L.';

  @override
  String get scannerTitle => 'Ler garrafa ou lata';

  @override
  String get scannerFlashOn => 'Ligar a lanterna';

  @override
  String get scannerFlashOff => 'Desligar a lanterna';

  @override
  String get scannerCameraUnavailable =>
      'Câmara indisponível. Escreve o código.';

  @override
  String get scannerHint => 'Aponta a câmara para o código de barras';

  @override
  String get scannerTypeCode => 'Escrever o código';

  @override
  String get manualTitle => 'Escreve o número do código de barras';

  @override
  String get manualSubtitle => 'É o número impresso por baixo das barras.';

  @override
  String get manualHint => 'Número de 13 dígitos';

  @override
  String get manualCheck => 'Verificar código';

  @override
  String get formIntro =>
      'Diz-nos o que é. As tuas respostas são partilhadas com todos os que usam a app, para que ninguém o tenha de adicionar outra vez.';

  @override
  String get formPrefilled =>
      'Preenchido com dados do Open Food Facts. Confirma antes de adicionar.';

  @override
  String get formName => 'Nome';

  @override
  String get formNameEmpty => 'Escreve o nome';

  @override
  String get formNameTooLong => 'Usa um nome mais curto';

  @override
  String get formCapacity => 'Capacidade (litros)';

  @override
  String get formCapacityInvalid => 'Indica os litros, p. ex. 0,33';

  @override
  String get formType => 'Tipo';

  @override
  String get formMaterial => 'Material';

  @override
  String get formVoltaSymbol => 'Tem o símbolo Volta?';

  @override
  String get formChooseOne => 'Escolhe uma opção';

  @override
  String get formAdd => 'Adicionar produto';

  @override
  String get typeCan => 'Lata';

  @override
  String get typeCarton => 'Pacote';

  @override
  String get typeBottle => 'Garrafa';

  @override
  String get materialPlastic => 'Plástico';

  @override
  String get materialMetal => 'Metal';

  @override
  String get materialGlass => 'Vidro';

  @override
  String get materialOther => 'Outro';

  @override
  String get materialPlasticShort => 'plástico';

  @override
  String get materialMetalShort => 'lata';

  @override
  String get materialGlassShort => 'vidro';

  @override
  String get materialOtherShort => 'outro';

  @override
  String scanTimeToday(String time) {
    return 'Hoje, $time';
  }

  @override
  String get scanTimeYesterday => 'Ontem';

  @override
  String get settingsTitle => 'Definições';

  @override
  String get settingsLanguage => 'IDIOMA';

  @override
  String get settingsLanguageSystem => 'Idioma do telemóvel';

  @override
  String get settingsTheme => 'TEMA';

  @override
  String get settingsThemeSystem => 'Igual ao telemóvel';

  @override
  String get settingsLight => 'Claro';

  @override
  String get settingsDark => 'Escuro';

  @override
  String get settingsAccount => 'CONTA';

  @override
  String get accountExplain =>
      'Opcional. Inicia sessão para guardares a tua carteira, o histórico e as definições e os recuperares noutro telemóvel.';

  @override
  String get accountSignIn => 'Iniciar sessão com o Google';

  @override
  String get accountSignedIn =>
      'A tua carteira, o histórico e as definições ficam guardados nesta conta.';

  @override
  String get accountSignOut => 'Terminar sessão';

  @override
  String get accountSignedOut =>
      'Sessão terminada. Os teus dados ficam neste telemóvel.';

  @override
  String get accountUnavailable =>
      'O início de sessão não está configurado nesta versão da app.';

  @override
  String get accountFailed =>
      'Não foi possível iniciar sessão. Verifica a ligação à internet e tenta de novo.';

  @override
  String get accountChooseTitle => 'Que carteira queres manter?';

  @override
  String get accountChooseBody =>
      'Este telemóvel e a tua conta têm carteiras diferentes. A que mantiveres substitui a outra, com o histórico e as definições.';

  @override
  String accountChooseAccount(String balance, String returned) {
    return 'Conta: $balance em casa · $returned devolvidos';
  }

  @override
  String accountChoosePhone(String balance, String returned) {
    return 'Este telemóvel: $balance em casa · $returned devolvidos';
  }

  @override
  String get accountUseAccount => 'Usar a da minha conta';

  @override
  String get accountKeepPhone => 'Manter a deste telemóvel';
}
