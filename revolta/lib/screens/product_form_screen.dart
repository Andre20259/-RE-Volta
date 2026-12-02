import 'package:flutter/material.dart';

import 'package:revolta/data/scan_service.dart';
import 'package:revolta/models/product.dart';
import 'package:revolta/models/scan_result.dart';
import 'package:revolta/screens/result_screen.dart';
import 'package:revolta/state/wallet.dart';
import 'package:revolta/theme.dart';

/// Asks what a valid but unknown barcode is, then shows its result (S3/S4).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    required this.ean,
    required this.scanService,
    required this.wallet,
  });

  final String ean;
  final ScanService scanService;
  final Wallet wallet;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  ScanResult? _result;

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
      return ResultScreen(result: result, wallet: widget.wallet);
    }
    final textTheme = TextTheme.of(context);
    final muted = textTheme.bodyLarge?.copyWith(color: AppColors.textMuted);
    return Scaffold(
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
                          'Product not found',
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Tell us what it is. Your answers are shared with '
                          'everyone using the app, so nobody has to add it '
                          'again.',
                          style: muted,
                        ),
                        Text('EAN ${widget.ean}', style: muted),
                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          maxLength: 60,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            border: OutlineInputBorder(),
                          ),
                          validator: (text) {
                            final name = (text ?? '').trim();
                            if (name.isEmpty) return 'Enter the name';
                            // maxLength counts what's on screen; the shared
                            // database's 60 counts code points (emoji are longer).
                            if (name.length > 60) return 'Use a shorter name';
                            return null;
                          },
                          onSaved: (text) => _name = text!.trim(),
                        ),
                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Capacity (litres)',
                            border: OutlineInputBorder(),
                          ),
                          // 330 meant as ml fails the 20 L limit.
                          validator: (text) => switch (_parseLiters(text)) {
                            final l? when l > 0 && l <= 20 => null,
                            _ => 'Enter litres, e.g. 0.33',
                          },
                          onSaved: (text) => _liters = _parseLiters(text)!,
                        ),
                        _ChoiceField<ContainerType>(
                          label: 'Type',
                          choices: {
                            for (final t in ContainerType.values) t: t.label,
                          },
                          onSaved: (value) => _type = value!,
                        ),
                        _ChoiceField<ContainerMaterial>(
                          label: 'Material',
                          choices: {
                            for (final m in const [
                              ContainerMaterial.plastic,
                              ContainerMaterial.metal,
                              ContainerMaterial.glass,
                            ])
                              m: m.label,
                          },
                          onSaved: (value) => _material = value!,
                        ),
                        _ChoiceField<bool>(
                          label: 'Does it show the Volta symbol?',
                          choices: const {true: 'Yes', false: 'No'},
                          onSaved: (value) => _hasVoltaSymbol = value!,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                child: const Text('Add product'),
              ),
              const SizedBox(height: 8),
              // Back to the scanner, nothing saved.
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Scan next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One question answered by tapping a segment; nothing chosen at first.
class _ChoiceField<T extends Object> extends StatelessWidget {
  const _ChoiceField({
    required this.label,
    required this.choices,
    required this.onSaved,
  });

  final String label;
  final Map<T, String> choices;
  final FormFieldSetter<T> onSaved;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    return FormField<T>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => value == null ? 'Choose one' : null,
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
