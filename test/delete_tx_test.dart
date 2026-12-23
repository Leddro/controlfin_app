import 'package:financas_app/main.dart';
import 'package:financas_app/models/tx.dart';
import 'package:financas_app/pages/home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('lançamento avulso só é excluído depois de confirmar',
      (tester) async {
    final results = <String?>[];
    final tx = Tx(
        id: 'a',
        type: TxType.expense,
        amount: 40,
        category: 'Outros',
        description: 'Padaria',
        date: DateTime(2026, 12, 3));
    await tester.pumpWidget(FinancasApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await askDeleteTx(context, tx)),
          child: const Text('abrir'),
        ),
      ),
    ));
    for (final button in ['Cancelar', 'Excluir']) {
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Padaria'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }
    expect(results, [null, 'one']);
  });
}
