import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:revolta/data/scan_service.dart';
import 'package:revolta/l10n/app_localizations.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/coach_marks.dart';
import 'package:revolta/screens/result_screen.dart';
import 'package:revolta/state/settings.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/utils/format.dart';

/// Asks what a valid but unknown barcode is, then shows its result (S3/S4).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    required this.ean,
    required this.scanService,
    required this.wallet,
    required this.settings,
    this.suggestion,
  });

  final String ean;

  /// What Open Food Facts knows, to pre-fill the answers. Never the symbol:
  /// only the person holding the container can see it.
  final ProductSuggestion? suggestion;
  final ScanService scanService;
  final Wallet wallet;
  final Settings settings;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> with CoachMarks {
  final _form = GlobalKey<FormState>();
  final _prefilledKey = GlobalKey();
  final _symbolKey = GlobalKey();
  final _addKey = GlobalKey();
  ScanResult? _result;

  @override
  Settings get settings => widget.settings;

  @override
  ({Tour tour, List<GlobalKey> keys})? nextTour() =>
      _result != null || settings.tourSeen(Tour.form)
      ? null
      : (
          tour: Tour.form,
          keys: [
            if (widget.suggestion != null) _prefilledKey,
            _symbolKey,
            _addKey,
          ],
        );

  // Set by the fields' onSaved once the form validates.
  late String _name;
  late double _liters;
  late ContainerType _type;
  late ContainerMaterial _material;
  late bool _hasVoltaSymbol;

  static double? _parseLiters(String? text) =>
      double.tryParse((text ?? '').trim().replaceAll(',', '.'));

  void _submit() {
    final form = _form.currentState!;
    if (!form.validate()) return;
    form.save();
    // ??= so a double tap can't add the product twice.
    setState(
      () => _result ??= widget.scanService.addProduct(
        ean: widget.ean,
        name: _name,
        liters: _liters,
        type: _type,
        material: _material,
        hasVoltaSymbol: _hasVoltaSymbol,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Shown in this same route, so leaving it goes back to the scanner.
    if (_result case final result?) {
      return ResultScreen(
        result: result,
        wallet: widget.wallet,
        settings: settings,
      );
    }
    final l = AppLocalizations.of(context);
    final textTheme = TextTheme.of(context);
    final muted = textTheme.bodyLarge?.copyWith(
      color: ColorScheme.of(context).onSurfaceVariant,
    );
    final suggestion = widget.suggestion;
    final liters = suggestion?.liters;
    return backSkipsTour(
      Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          Text(
                            l.productNotFound,
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(l.formIntro, style: muted),
                          Text('EAN ${widget.ean}', style: muted),
                          if (suggestion != null)
                            coachMark(
                              key: _prefilledKey,
                              title: l.tourPrefilledTitle,
                              text: l.tourPrefilledBody,
                              child: Text(l.formPrefilled, style: muted),
                            ),
                          TextFormField(
                            initialValue: suggestion?.name,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            maxLength: 60,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: l.formName,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (text) {
                              final name = (text ?? '').trim();
                              if (name.isEmpty) return l.formNameEmpty;
                              // maxLength counts what's on screen; the shared
                              // database's 60 counts code points (emoji are longer).
                              if (name.length > 60) return l.formNameTooLong;
                              return null;
                            },
                            onSaved: (text) => _name = text!.trim(),
                          ),
                          TextFormField(
                            // "1" rather than "1.0"; "0,33" in Portuguese.
                            initialValue: liters == null
                                ? null
                                : NumberFormat(
                                    '0.###',
                                    l.localeName,
                                  ).format(liters),
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l.formCapacity,
                              border: const OutlineInputBorder(),
                            ),
                            // 330 meant as ml fails the 20 L limit.
                            validator: (text) => switch (_parseLiters(text)) {
                              final parsed? when parsed > 0 && parsed <= 20 =>
                                null,
                              _ => l.formCapacityInvalid,
                            },
                            onSaved: (text) => _liters = _parseLiters(text)!,
                          ),
                          _ChoiceField<ContainerType>(
                            label: l.formType,
                            initialValue: suggestion?.type,
                            choices: {
                              for (final t in ContainerType.values)
                                t: containerTypeLabel(t, l),
                            },
                            onSaved: (value) => _type = value!,
                          ),
                          _ChoiceField<ContainerMaterial>(
                            label: l.formMaterial,
                            initialValue: suggestion?.material,
                            choices: {
                              for (final m in const [
                                ContainerMaterial.plastic,
                                ContainerMaterial.metal,
                                ContainerMaterial.glass,
                              ])
                                m: materialLabel(m, l),
                            },
                            onSaved: (value) => _material = value!,
                          ),
                          coachMark(
                            key: _symbolKey,
                            title: l.formVoltaSymbol,
                            text: l.tourSymbolBody,
                            child: _ChoiceField<bool>(
                              label: l.formVoltaSymbol,
                              choices: {true: l.yes, false: l.no},
                              onSaved: (value) => _hasVoltaSymbol = value!,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                coachMark(
                  key: _addKey,
                  title: l.formAdd,
                  text: l.tourAddBody,
                  last: true,
                  radius: BorderRadius.circular(16),
                  child: FilledButton(
                    onPressed: _submit,
                    child: Text(l.formAdd),
                  ),
                ),
                const SizedBox(height: 8),
                // Back to the scanner, nothing saved.
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.scanNext),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One question answered by tapping a segment; nothing chosen at first
/// unless Open Food Facts suggested an answer.
class _ChoiceField<T extends Object> extends StatelessWidget {
  const _ChoiceField({
    required this.label,
    required this.choices,
    required this.onSaved,
    this.initialValue,
  });

  final String label;
  final Map<T, String> choices;
  final FormFieldSetter<T> onSaved;
  final T? initialValue;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    return FormField<T>(
      initialValue: initialValue,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) =>
          value == null ? AppLocalizations.of(context).formChooseOne : null,
      onSaved: onSaved,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(label, style: textTheme.titleMedium),
          SegmentedButton<T>(
            segments: [
              for (final MapEntry(:key, :value) in choices.entries)
                ButtonSegment(value: key, label: Text(value)),
            ],
            selected: {?field.value},
            emptySelectionAllowed: true,
            // The check mark doesn't fit three segments at 320 px.
            showSelectedIcon: false,
            onSelectionChanged: (selected) =>
                field.didChange(selected.firstOrNull),
          ),
          if (field.errorText case final error?)
            Text(
              error,
              style: textTheme.bodySmall?.copyWith(
                color: ColorScheme.of(context).error,
              ),
            ),
        ],
      ),
    );
  }
}
