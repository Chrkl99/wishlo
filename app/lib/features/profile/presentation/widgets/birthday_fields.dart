import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/birthday.dart';

/// Tag / Monat / Jahr als Auswahlfelder. Meldet nur gültige Daten nach außen
/// (sonst null). Das Jahr ist optional, außer [yearRequired].
class BirthdayFields extends StatefulWidget {
  const BirthdayFields({
    required this.onChanged,
    this.initial,
    this.yearRequired = false,
    this.firstYear,
    super.key,
  });

  final Birthday? initial;
  final bool yearRequired;
  final int? firstYear;
  final ValueChanged<Birthday?> onChanged;

  @override
  State<BirthdayFields> createState() => _BirthdayFieldsState();
}

class _BirthdayFieldsState extends State<BirthdayFields> {
  int? _day;
  int? _month;
  int? _year;

  @override
  void initState() {
    super.initState();
    _day = widget.initial?.day;
    _month = widget.initial?.month;
    _year = widget.initial?.year;
  }

  bool get _complete =>
      _day != null && _month != null && (!widget.yearRequired || _year != null);

  bool get _invalid => _complete && !Birthday.isValid(_day!, _month!, _year);

  void _emit() {
    widget.onChanged(
      _complete && !_invalid
          ? Birthday(day: _day!, month: _month!, year: _year)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final thisYear = DateTime.now().year;
    final firstYear = widget.firstYear ?? thisYear - 110;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                key: const Key('birthday-day'),
                initialValue: _day,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.birthdayDay,
                  contentPadding: _pad,
                ),
                items: [
                  for (var d = 1; d <= 31; d++)
                    DropdownMenuItem(value: d, child: Text('$d')),
                ],
                onChanged: (v) => setState(() {
                  _day = v;
                  _emit();
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: DropdownButtonFormField<int>(
                key: const Key('birthday-month'),
                initialValue: _month,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.birthdayMonth,
                  contentPadding: _pad,
                ),
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(
                      value: m,
                      child: Text(
                        DateFormat.MMMM(locale).format(DateTime(2000, m)),
                      ),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _month = v;
                  _emit();
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<int?>(
                key: const Key('birthday-year'),
                initialValue: _year,
                isExpanded: true,
                decoration: InputDecoration(
                  contentPadding: _pad,
                  labelText: widget.yearRequired
                      ? l10n.birthdayYear
                      : l10n.birthdayYearOptional,
                ),
                items: [
                  if (!widget.yearRequired)
                    const DropdownMenuItem<int?>(value: null, child: Text('–')),
                  for (var y = thisYear; y >= firstYear; y--)
                    DropdownMenuItem<int?>(value: y, child: Text('$y')),
                ],
                onChanged: (v) => setState(() {
                  _year = v;
                  _emit();
                }),
              ),
            ),
          ],
        ),
        if (_invalid)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.birthdayInvalid,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}

/// Etwas schmalere Innenabstände für die drei Felder nebeneinander.
const _pad = EdgeInsets.symmetric(horizontal: 12, vertical: 14);
