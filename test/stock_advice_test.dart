import 'dart:math' as math;

import 'package:financas_app/models/market/market_data.dart';
import 'package:financas_app/models/market/portfolio_engine.dart';
import 'package:financas_app/models/market/stock_advice.dart';
import 'package:financas_app/models/market/tickers.dart';
import 'package:financas_app/services/market/market_sources.dart';
import 'package:flutter_test/flutter_test.dart';

import 'portfolio_test.dart' show synthetic;

/// Série que segue o "mercado" (choque comum) ou só o próprio ruído.
PriceSeries _series(String s, {required bool followsMarket, int seed = 1}) =>
    synthetic(s, 0.01, followsMarket ? 1.0 : 0.0, followsMarket ? 0.01 : 0.08,
        seed: seed);

StockIdea _idea(
  String symbol, {
  double price = 10,
  double? gordon,
  double? graham,
  double? netIncome = 1e9,
  double score = 0,
  double dividends = 0,
  bool followsMarket = true,
  int seed = 1,
}) =>
    StockIdea(
      quote: StockQuote(
        symbol: symbol,
        price: price,
        dividends12m: dividends,
        netIncome: netIncome,
        history: _series(symbol, followsMarket: followsMarket, seed: seed),
      ),
      beta: 1,
      requiredReturn: 0.15,
      gordonFairPrice: gordon,
      grahamFairPrice: graham,
      score: score,
    );

void main() {
  group('Graham', () {
    test('preço justo = √(22,5 × LPA × VPA)', () {
      expect(grahamFairPrice(2, 20), closeTo(math.sqrt(22.5 * 2 * 20), 1e-9));
      expect(grahamFairPrice(-1, 20), isNull, reason: 'prejuízo');
      expect(grahamFairPrice(2, -5), isNull, reason: 'patrimônio negativo');
      expect(grahamFairPrice(null, 20), isNull);
    });

    test('LPA e VPA pelo valor de mercado também valem para units', () {
      // Unit a R$ 30 de uma empresa de R$ 30 bi (1 bi de units): lucro de
      // R$ 3 bi = R$ 3 por unit, mesmo que a empresa tenha 3 bi de ações.
      const q = StockQuote(
        symbol: 'TAEE11',
        price: 30,
        dividends12m: 0,
        marketCap: 30e9,
        netIncome: 3e9,
        equity: 15e9,
        history: PriceSeries('TAEE11', {}),
      );
      expect(q.earningsPerShare, closeTo(3, 1e-9));
      expect(q.bookValuePerShare, closeTo(15, 1e-9));
      const semValor = StockQuote(
        symbol: 'X',
        price: 30,
        dividends12m: 0,
        netIncome: 3e9,
        history: PriceSeries('X', {}),
      );
      expect(semValor.earningsPerShare, isNull);
    });

    test('ranking usa a média de Gordon e Graham', () {
      final market = synthetic('BOVA11.SAO', 0.01, 1, 0.02, seed: 2);
      StockQuote q(String s, double price, double div, double ni, double eq,
              int seed) =>
          StockQuote(
            symbol: s,
            price: price,
            dividends12m: div,
            marketCap: price * 1e9,
            netIncome: ni,
            equity: eq,
            history: synthetic(s, 0.01, 1, 0.03, seed: seed),
          );
      final ideas = PortfolioEngine.rankStocks(
        [
          // P/L 4 e P/VP 0,8: Graham bem acima do preço.
          q('BARATA', 20, 0, 5e9, 25e9, 7),
          // P/L 50 e P/VP 10: Graham bem abaixo.
          q('CARA', 50, 0, 1e9, 5e9, 8),
        ],
        market,
        MacroSnapshot(
          selic: 13.75,
          ipca12m: 4.6,
          ipcaLongTerm: 4.0,
          fetchedAt: DateTime(2026, 11, 15),
        ),
      );
      expect(ideas.first.quote.symbol, 'BARATA');
      final barata = ideas.first;
      expect(barata.grahamFairPrice,
          closeTo(math.sqrt(22.5 * 5 * 25), 1e-6)); // LPA 5, VPA 25
      expect(barata.gordonFairPrice, isNull);
      // Sem Gordon, o desconto médio é só o de Graham.
      expect(barata.upside, closeTo(barata.grahamUpside!, 1e-9));
    });
  });

  group('tickers', () {
    test('ação de empresa: ON, PN e units conhecidas', () {
      expect(isCompanyStock('PETR4'), isTrue);
      expect(isCompanyStock('wege3'), isTrue);
      expect(isCompanyStock('TAEE11'), isTrue);
      expect(isCompanyStock('HGLG11'), isFalse, reason: 'FII');
      expect(isCompanyStock('BOVA11'), isFalse, reason: 'ETF');
      expect(isCompanyStock('AAPL34'), isFalse, reason: 'BDR');
    });
  });

  group('Yahoo: lucro e patrimônio', () {
    Map<String, Object> series(String type, List<(String, String, num)> pts) =>
        {
          'meta': {
            'type': [type]
          },
          type: [
            for (final (date, cur, v) in pts)
              {
                'asOfDate': date,
                'currencyCode': cur,
                'reportedValue': {'raw': v},
              },
          ],
        };

    test('pega o mais recente e converte dólar', () {
      final json = {
        'timeseries': {
          'result': [
            series('trailingNetIncomeCommonStockholders', [
              ('2026-09-30', 'USD', 20e9),
              ('2026-06-30', 'USD', 10e9),
            ]),
            series('quarterlyCommonStockEquity', [
              ('2026-06-30', 'USD', 90e9),
            ]),
            series('quarterlyOrdinarySharesNumber', [
              ('2026-06-30', 'USD', 13e9),
            ]),
          ],
        },
      };
      final f = parseYahooFundamentals(json, usdBrl: 5);
      expect(f.netIncome, 100e9);
      expect(f.equity, 450e9);
      expect(f.shares, 13e9, reason: 'quantidade não é dinheiro');
      expect(parseYahooFundamentals(json).netIncome, isNull,
          reason: 'sem câmbio não dá para converter');
    });

    test('BDR: só aceita balanço em dólar, sem converter', () {
      Fundamentals parse(String cur) => parseYahooFundamentals({
            'timeseries': {
              'result': [
                series('trailingNetIncomeCommonStockholders',
                    [('2026-09-30', cur, 2e9)]),
                series(
                    'quarterlyCommonStockEquity', [('2026-09-30', cur, 15e9)]),
              ],
            },
          }, currency: 'USD');
      expect(parse('USD').netIncome, 2e9);
      expect(parse('USD').equity, 15e9);
      expect(parse('BRL').netIncome, isNull, reason: 'PagSeguro, XP, Inter');
      expect(parse('BRL').equity, isNull);
      expect(parse('EUR').netIncome, isNull);
    });

    test('em reais fica como está; resposta vazia não quebra', () {
      final f = parseYahooFundamentals({
        'timeseries': {
          'result': [
            series('trailingNetIncomeCommonStockholders',
                [('2026-09-30', 'BRL', 6.27e9)]),
            {
              'meta': {
                'type': ['quarterlyCommonStockEquity']
              },
            },
          ],
        },
      });
      expect(f.netIncome, 6.27e9);
      expect(f.equity, isNull);
      expect(parseYahooFundamentals(null).netIncome, isNull);
    });
  });

  group('ações da carteira', () {
    test('veredito de cada ação que o usuário tem', () {
      final ideas = [
        _idea('BARA3', graham: 20, gordon: 14, seed: 3), // +70%
        _idea('JUST3', graham: 11, gordon: 10, seed: 4), // +5%
        _idea('MEIO3', graham: 8, gordon: 9, seed: 7), // -15%
        _idea('CARA3', graham: 5, gordon: 6, seed: 5), // -45%
        _idea('PREJ3', netIncome: -1e6, gordon: 30, seed: 6),
      ];
      final advice = adviseStocks(ideas: ideas, heldValues: {
        'BARA3': 1000,
        'JUST3': 1000,
        'MEIO3': 1000,
        'CARA3': 1000,
        'PREJ3': 1000,
        'NOVA3': 1000,
      });
      final v = {for (final r in advice.held) r.ticker: r.verdict};
      expect(v['BARA3'], HeldVerdict.reinforce);
      expect(v['JUST3'], HeldVerdict.keep);
      expect(v['MEIO3'], HeldVerdict.hold, reason: 'cara, mas menos de 50%');
      expect(v['CARA3'], HeldVerdict.sell, reason: 'mais de 50% acima');
      expect(v['PREJ3'], HeldVerdict.sell, reason: 'Graham exige lucro');
      expect(v['NOVA3'], HeldVerdict.noData);
      expect(advice.held.first.share, closeTo(1 / 6, 1e-9));
    });

    test('BDR: avaliado pela empresa lá fora, fora das sugestões', () {
      // Lucro 10, patrimônio 50, valor de mercado 1000 e preço 100 (US$):
      // LPA 1, VPA 5, Graham = √(22,5 × 1 × 5) ≈ 10,6 → −89%.
      final nvda = StockQuote(
        symbol: 'NVDC34',
        price: 100,
        dividends12m: 0.04,
        marketCap: 1000,
        netIncome: 10,
        equity: 50,
        history: _series('NVDC34', followsMarket: true),
        underlying: 'NVDA',
      );
      final idea = PortfolioEngine.bdrIdea(nvda);
      expect(idea.grahamFairPrice, closeTo(math.sqrt(22.5 * 5), 1e-9));
      expect(idea.gordonFairPrice, isNull);
      final advice = adviseStocks(
        ideas: [_idea('BARA3', graham: 20, seed: 3)],
        heldOnly: [idea],
        heldValues: {'NVDC34': 1000, 'BARA3': 1000},
      );
      final r = advice.held.firstWhere((r) => r.ticker == 'NVDC34');
      expect(r.verdict, HeldVerdict.sell);
      expect(r.reason, contains('NVDA'));
      expect(advice.suggestions.any((s) => s.idea.quote.symbol == 'NVDC34'),
          isFalse);
    });

    test('BDR fora da tabela: não promete dados que não chegam', () {
      final held = adviseStocks(
        ideas: const [],
        heldValues: {'ZZZZ34': 1000, 'NVDC34': 1000},
      ).held;
      String reason(String t) => held.firstWhere((r) => r.ticker == t).reason;
      expect(held.every((r) => r.verdict == HeldVerdict.noData), isTrue);
      expect(reason('ZZZZ34'), isNot(contains('próxima atualização')));
      expect(reason('NVDC34'), contains('próxima atualização'));
    });

    test('FIIs pelos rendimentos contra a média', () {
      FundQuote f(String s, double dy, {int months = 12}) => FundQuote(
          symbol: s, price: 10, dividends12m: dy * 10, months: months);
      final reviews = adviseFunds(
        referenceDy: 0.10,
        funds: [
          f('BOMM11', 0.12),
          f('ALTO11', 0.20),
          f('MEDI11', 0.10),
          f('FRAC11', 0.07),
          f('RUIM11', 0.05),
          f('ZERO11', 0),
          f('NOVO11', 0.02, months: 4),
        ],
        heldValues: {
          for (final t in [
            'BOMM11',
            'ALTO11',
            'MEDI11',
            'FRAC11',
            'RUIM11',
            'ZERO11'
          ]) ...{
            t: 1000.0,
          },
          'NOVO11': 1000,
          'SEMD11': 1000,
        },
      );
      final v = {for (final r in reviews) r.ticker: r.verdict};
      expect(v['BOMM11'], HeldVerdict.reinforce);
      expect(v['ALTO11'], HeldVerdict.keep, reason: 'DY alto demais: risco');
      expect(v['MEDI11'], HeldVerdict.keep);
      expect(v['FRAC11'], HeldVerdict.hold);
      expect(v['RUIM11'], HeldVerdict.sell);
      expect(v['ZERO11'], HeldVerdict.noData,
          reason: 'pode ser um ETF que reinveste');
      expect(v['NOVO11'], HeldVerdict.noData, reason: 'menos de 12 meses');
      expect(v['SEMD11'], HeldVerdict.noData);
      expect(reviews.firstWhere((r) => r.ticker == 'BOMM11').reason,
          contains('12,0%'));
    });

    test('tickers: BDR, FII e o ticker lá fora', () {
      expect(isBdr('NVDC34'), isTrue);
      expect(isBdr('AAPL34'), isTrue);
      expect(isBdr('PETR4'), isFalse);
      expect(bdrUnderlying('NVDC34'), 'NVDA');
      expect(bdrUnderlying('AAPL34'), 'AAPL');
      expect(bdrUnderlying('jbss32'), 'JBS', reason: 'JBSS é outra empresa');
      expect(bdrUnderlying('AURA33'), 'AUGO', reason: 'AURA é outra empresa');
      expect(bdrUnderlying('BERK34'), 'BRK-A',
          reason: 'o Yahoo conta as ações em unidades da classe A');
      expect(bdrUnderlying('ZZZZ34'), isNull, reason: 'não adivinha');
      expect(bdrUnderlying('PETR4'), isNull);
      expect(guessAssetClass('NVDC34'), AssetClass.global);
      for (final etf in ['GOLD11', 'XINA11', 'ACWI11', 'BOVX11']) {
        expect(isFii(etf), isFalse, reason: '$etf é ETF');
      }
      expect(isFii('MXRF11'), isTrue);
      expect(isFii('BOVA11'), isFalse, reason: 'ETF');
      expect(isFii('TAEE11'), isFalse, reason: 'unit de empresa');
      expect(isCompanyStock('NVDC34'), isFalse);
    });

    test('barata mas concentrada: manter e diversificar', () {
      final advice = adviseStocks(
        ideas: [_idea('BARA3', graham: 20, seed: 3), _idea('OUTR3', seed: 4)],
        heldValues: {'BARA3': 9000, 'OUTR3': 1000},
      );
      final bara = advice.held.firstWhere((r) => r.ticker == 'BARA3');
      expect(bara.verdict, HeldVerdict.keep);
      expect(bara.reason, contains('90%'));
    });

    test(
        'sugestões: fora da carteira, sem caras nem prejuízo, e as que '
        'oscilam diferente vêm antes', () {
      final ideas = [
        _idea('TENH3', graham: 20, seed: 3),
        // Mesma nota; uma segue o mercado (como a do usuário), a outra não.
        _idea('JUNT3', graham: 20, seed: 4),
        _idea('DIFE3', graham: 20, followsMarket: false, seed: 5),
        _idea('CARA3', graham: 5, score: 3, seed: 6),
        _idea('PREJ3', netIncome: -1, gordon: 30, score: 3, seed: 7),
      ];
      final advice = adviseStocks(ideas: ideas, heldValues: {'TENH3': 1000});
      final tickers = [for (final s in advice.suggestions) s.idea.quote.symbol];
      expect(tickers, ['DIFE3', 'JUNT3']);
      final dife = advice.suggestions.first;
      expect(dife.correlation, lessThan(0.5));
      expect(dife.reasons.join(), contains('Oscila diferente'));
      expect(advice.suggestions.last.correlation, greaterThan(0.5));
    });

    test('sem ações: sugere as mais bem avaliadas e explica o ETF', () {
      final advice = adviseStocks(
        ideas: [
          _idea('AAAA3', graham: 20, score: 1, seed: 3),
          _idea('BBBB3', graham: 20, score: 2, seed: 4),
        ],
        heldValues: const {},
      );
      expect(advice.held, isEmpty);
      expect(advice.suggestions.first.idea.quote.symbol, 'BBBB3');
      expect(advice.suggestions.first.correlation, isNull);
      expect(advice.summary, contains('BOVA11'));
    });
  });
}
