import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/tx.dart';
import 'app_colors.dart';

final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

/// Entradas, saídas e saldo do mês, com a divisão débito/crédito.
class SummaryCard extends StatelessWidget {
  final List<Tx> txs;

  const SummaryCard({super.key, required this.txs});

  double _sum(TxType type) =>
      txs.where((t) => t.type == type).fold(0.0, (s, t) => s + t.amount);

  @override
  Widget build(BuildContext context) {
    final income = _sum(TxType.income);
    final expense = _sum(TxType.expense);
    final balance = income - expense;
    final theme = Theme.of(context);
    Widget cell(String label, double v, Color? color) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: theme.textTheme.bodyMedium),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_money.format(v),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700, color: color)),
            ),
          ]),
        );
    final credit = txs
        .where((t) => t.type == TxType.expense && t.isCredit)
        .fold(0.0, (s, t) => s + t.amount);
    // Sem cartão em volta: o saldo é o número principal da tela.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Saldo do mês', style: theme.textTheme.bodyLarge),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(_money.format(balance),
              style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: balance >= 0 ? Colors.white : AppColors.loss)),
        ),
        const SizedBox(height: 16),
        Row(children: [
          cell('Entradas', income, AppColors.gain),
          const SizedBox(width: 12),
          cell('Saídas', expense, null),
        ]),
        if (credit > 0) ...[
          const SizedBox(height: 12),
          Text(
            'Das saídas, ${_money.format(expense - credit)} no débito/Pix e '
            '${_money.format(credit)} no crédito.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ]),
    );
  }
}
