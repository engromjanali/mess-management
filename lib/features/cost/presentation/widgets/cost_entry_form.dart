import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/member_dropdown_item.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_formatters.dart';

/// Reusable Cost entry form — used both in the "Cost Entry" tab (add) and in
/// a bottom sheet (edit). Collects a person, a date + time, and a dynamic list
/// of product / price rows, showing a live running total.
class CostEntryForm extends StatefulWidget {
  const CostEntryForm({required this.members, required this.onSubmit, this.existing, super.key});

  final List<CostMemberEntity> members;
  final CostEntity? existing;
  final void Function({required String personId, required DateTime date, required List<CostItemEntity> items}) onSubmit;

  @override
  State<CostEntryForm> createState() => _CostEntryFormState();
}

class _ItemRow {
  final TextEditingController product;
  final TextEditingController price;
  final FocusNode productFocus = FocusNode();
  final FocusNode priceFocus = FocusNode();
  _ItemRow({String product = '', String price = ''}) : product = TextEditingController(text: product), price = TextEditingController(text: price);

  void dispose() {
    product.dispose();
    price.dispose();
    productFocus.dispose();
    priceFocus.dispose();
  }
}

class _CostEntryFormState extends State<CostEntryForm> {
  final _formKey = GlobalKey<FormState>();
  late String? _personId;
  late DateTime _date;
  late List<_ItemRow> _rows;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _personId = existing?.personId ?? (widget.members.isNotEmpty ? widget.members.first.id : null);
    _date = existing?.date ?? DateTime.now();
    _rows = existing != null && existing.items.isNotEmpty ? existing.items.map((i) => _ItemRow(product: i.product, price: CostFormatters.plainAmount(i.price))).toList() : [_ItemRow()];
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  double get _total {
    var sum = 0.0;
    for (final r in _rows) {
      sum += double.tryParse(r.price.text.trim()) ?? 0;
    }
    return sum;
  }

  void _addRow() {
    final row = _ItemRow();
    setState(() => _rows.add(row));
    _focusProduct(row);
  }

  void _focusProduct(_ItemRow row) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rows.contains(row)) return;
      row.productFocus.requestFocus();
      final fieldContext = row.productFocus.context;
      if (fieldContext != null) Scrollable.ensureVisible(fieldContext, duration: const Duration(milliseconds: 200), alignment: 0.5);
    });
  }

  void _nextProduct(_ItemRow row) {
    final index = _rows.indexOf(row);
    if (index < 0) return;
    if (index == _rows.length - 1) {
      if (row.product.text.trim().isEmpty || (double.tryParse(row.price.text.trim()) ?? 0) <= 0) return;
      _addRow();
    } else {
      _focusProduct(_rows[index + 1]);
    }
  }

  void _removeRow(int i) {
    setState(() {
      _rows.removeAt(i).dispose();
      if (_rows.isEmpty) _rows.add(_ItemRow());
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, locale: const Locale('en'), initialDate: _date, firstDate: DateTime(_date.year - 2), lastDate: DateTime(_date.year + 2));
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, _date.hour, _date.minute));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date), builder: (context, child) => Localizations.override(context: context, locale: const Locale('en'), child: child ?? const SizedBox.shrink()));
    if (picked != null) {
      setState(() => _date = DateTime(_date.year, _date.month, _date.day, picked.hour, picked.minute));
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_personId == null) {
      context.showErrorSnackBar(context.local.selectMember);
      return;
    }
    final items = <CostItemEntity>[];
    for (final r in _rows) {
      final product = r.product.text.trim();
      final price = double.tryParse(r.price.text.trim()) ?? 0;
      if (product.isEmpty || price <= 0) continue;
      items.add(CostItemEntity(product: product, price: price));
    }
    if (items.isEmpty) {
      context.showErrorSnackBar(context.local.addProductWithPrice);
      return;
    }
    widget.onSubmit(personId: _personId!, date: _date, items: items);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Label(context.local.member),
          DropdownButtonFormField<String>(
            initialValue: _personId,
            decoration: _decoration(context),
            items: [for (final m in widget.members) DropdownMenuItem(value: m.id, child: MemberDropdownItem(name: m.name, photoUrl: m.photoUrl))],
            onChanged: (v) => setState(() => _personId = v),
            validator: (v) => v == null ? context.local.selectMember : null,
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          // Date + time.
          Row(
            children: [
              Expanded(
                child: _PickerField(label: context.local.costDate, icon: Icons.calendar_today_rounded, value: CostFormatters.date(_date), onTap: _pickDate),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                child: _PickerField(label: context.local.costTime, icon: Icons.access_time_rounded, value: CostFormatters.time(_date), onTap: _pickTime),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          // Products.
          Row(
            children: [
              Expanded(child: _Label(context.local.products)),
              Flexible(child: TextButton.icon(
                onPressed: _addRow,
                icon: const Icon(Icons.add_rounded, size: Dimensions.iconSizeSmall),
                label: Text(context.local.addProduct, textAlign: TextAlign.center),
              )),
            ],
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          for (var i = 0; i < _rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
              key: ObjectKey(_rows[i]),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _rows[i].product,
                      focusNode: _rows[i].productFocus,
                      textInputAction: TextInputAction.next,
                      onFieldSubmitted: (_) => _rows[i].priceFocus.requestFocus(),
                      textCapitalization: TextCapitalization.words,
                      decoration: _decoration(context, hint: context.local.product),
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _rows[i].price,
                      focusNode: _rows[i].priceFocus,
                      textInputAction: TextInputAction.next,
                      onFieldSubmitted: (_) => _nextProduct(_rows[i]),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      decoration: _decoration(context, hint: context.local.price),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  IconButton(
                    tooltip: context.local.remove,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.remove_circle_outline_rounded, color: colors.errorColor),
                    onPressed: () => _removeRow(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          // Live total.
          Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(color: colors.primaryColor.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(
                  context.local.total,
                  style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: colors.textPrimaryColor),
                )),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                  CostFormatters.taka(_total),
                  style: AppTextStyles.sfProRoundedBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: colors.primaryColor),
                ))),
              ],
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          SizedBox(
            height: Dimensions.buttonHeight,
            child: ElevatedButton.icon(
              onPressed: _submit,
              icon: Icon(_isEdit ? Icons.save_rounded : Icons.check_rounded),
              label: Text(context.local.save),
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge))),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(BuildContext context, {String? hint}) {
    final colors = context.customThemeColors;
    return InputDecoration(
      isDense: true,
      hintText: hint,
      constraints: const BoxConstraints(minHeight: Dimensions.textFieldHeight),
      contentPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall + 2),
      filled: true,
      fillColor: colors.cardBackgroundColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        borderSide: BorderSide(color: colors.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        borderSide: BorderSide(color: colors.borderColor),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraSmall),
      child: Text(
        text,
        style: AppTextStyles.sfProRoundedSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: colors.textSecondaryColor),
      ),
    );
  }
}

/// A tappable field that shows a label and a picked value.
class _PickerField extends StatelessWidget {
  const _PickerField({required this.label, required this.icon, required this.value, required this.onTap});

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              color: colors.cardBackgroundColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              border: Border.all(color: colors.borderColor),
            ),
            child: Row(
              children: [
                Icon(icon, size: Dimensions.iconSizeSmall, color: colors.textSecondaryColor),
                const SizedBox(width: Dimensions.paddingSizeSmall),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sfProRoundedMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: colors.textPrimaryColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
