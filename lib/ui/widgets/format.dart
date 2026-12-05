/// Formatting in pt-BR, without pulling in intl for two formats.
library;

const _weekdays = [
  'segunda',
  'terça',
  'quarta',
  'quinta',
  'sexta',
  'sábado',
  'domingo',
];
const _months = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// "quarta, 23 de dezembro". The contract's `eventDate` has no time.
String formatEventDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} de ${_months[date.month - 1]}';

/// "R$ 100" for whole reais, "R$ 49,90" otherwise, with dots for thousands.
String formatMoney(int cents) {
  final reais = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final rest = cents % 100;
  return rest == 0
      ? 'R\$ $reais'
      : 'R\$ $reais,${rest.toString().padLeft(2, '0')}';
}

/// How many days until [date], from [now], counting calendar days.
int daysUntil(DateTime date, DateTime now) => DateTime(
  date.year,
  date.month,
  date.day,
).difference(DateTime(now.year, now.month, now.day)).inDays;
