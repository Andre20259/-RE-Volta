import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:revolta/data/ean.dart';
import 'package:revolta/data/scan_service.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/coach_marks.dart';
import 'package:revolta/screens/product_form_screen.dart';
import 'package:revolta/screens/result_screen.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';

/// S2: camera viewfinder, with typing the code as a fallback.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.scanService,
    required this.wallet,
    required this.settings,
  });

  final ScanService scanService;
  final Wallet wallet;
  final Settings settings;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> with CoachMarks {
  bool _busy = false;
  final _frameKey = GlobalKey();
  final _typeKey = GlobalKey();
  final _flashKey = GlobalKey();

  @override
  Settings get settings => widget.settings;

  @override
  // Not while a scan is looked up: its result would open over the tour.
  ({Tour tour, List<GlobalKey> keys})? nextTour() =>
      settings.tourSeen(Tour.scanner) || _busy
      ? null
      : (tour: Tour.scanner, keys: [_frameKey, _typeKey, _flashKey]);

  // Bottles and cans carry retail barcodes; skipping QR etc. scans faster.
  final _camera = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (touring) return; // a bottle in view must not end the tour
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code != null) _submit(code);
  }

  /// Called with each barcode, from the camera or the "type the code" sheet.
  Future<void> _submit(String code) async {
    if (_busy) return;
    setState(() => _busy = true);
    // Stop so the camera can't fire again behind the result screen.
    final wasRunning = _camera.value.isRunning;
    await _camera.stop();
    final result = await widget.scanService.submit(code);
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => result is UnknownProductResult && isValidEan(result.ean)
            ? ProductFormScreen(
                ean: result.ean,
                suggestion: result.suggestion,
                scanService: widget.scanService,
                wallet: widget.wallet,
                settings: settings,
              )
            : ResultScreen(
                result: result,
                wallet: widget.wallet,
                settings: settings,
              ),
      ),
    );
    if (!mounted) return;
    checkTours(); // a tour this scan put off shows now
    if (wasRunning) await _camera.start();
  }

  Future<void> _typeCode() async {
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _ManualCodeSheet(),
    );
    if (code == null || !mounted) return;
    await _submit(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return backSkipsTour(
      Scaffold(
        backgroundColor: AppColors.scannerDark,
        appBar: AppBar(
          backgroundColor: AppColors.scannerDark,
          foregroundColor: Colors.white,
          centerTitle: true,
          // Material's own tooltip: "Close" / "Fechar".
          leading: const CloseButton(),
          title: Text(
            l.scannerTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          actions: [
            coachMark(
              key: _flashKey,
              title: l.tourFlashTitle,
              text: l.tourFlashBody,
              last: true,
              radius: BorderRadius.circular(24),
              child: ValueListenableBuilder(
                valueListenable: _camera,
                builder: (context, state, _) {
                  final on = state.torchState == TorchState.on;
                  return IconButton(
                    icon: Icon(
                      on ? Icons.flash_on : Icons.flash_off,
                      color: on ? AppColors.torch : null,
                    ),
                    tooltip: on ? l.scannerFlashOff : l.scannerFlashOn,
                    // Disabled while the camera is off or the device has no flash.
                    onPressed:
                        state.isRunning &&
                            state.torchState != TorchState.unavailable
                        ? _camera.toggleTorch
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.scannerDark, AppColors.scannerDarker],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MobileScanner(
                        controller: _camera,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) => Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              l.scannerCameraUnavailable,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: coachMark(
                          key: _frameKey,
                          title: l.tourFrameTitle,
                          text: l.tourFrameBody,
                          radius: BorderRadius.circular(20),
                          child: const _ScanFrame(),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 40,
                      child: Text(
                        l.scannerHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (_busy)
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.scannerAccent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ColoredBox(
              color: ColorScheme.of(context).surfaceContainerLowest,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: coachMark(
                    key: _typeKey,
                    title: l.scannerTypeCode,
                    text: l.tourTypeCodeBody,
                    radius: BorderRadius.circular(16),
                    child: OutlinedButton(
                      onPressed: _busy ? null : _typeCode,
                      child: Text(l.scannerTypeCode),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The rounded frame the user lines the barcode up with.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AspectRatio(
        aspectRatio: 1.7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: AppColors.scannerAccent, width: 3),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: AppColors.scannerAccent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet for typing the number printed under the barcode.
class _ManualCodeSheet extends StatefulWidget {
  const _ManualCodeSheet();

  @override
  State<_ManualCodeSheet> createState() => _ManualCodeSheetState();
}

class _ManualCodeSheetState extends State<_ManualCodeSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _done() {
    final code = _controller.text.trim();
    if (code.isNotEmpty) Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      // Scrolls when the keyboard leaves too little room (the Portuguese
      // title takes two lines on a small phone).
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.manualTitle,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l.manualSubtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: ColorScheme.of(context).onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 13,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _done(),
              decoration: InputDecoration(
                hintText: l.manualHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => FilledButton(
                onPressed: _controller.text.isEmpty ? null : _done,
                child: Text(l.manualCheck),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
