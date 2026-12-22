/// Classificação de tickers da B3. Dart puro: o robô também usa para saber
/// quais tickers das carteiras são ações de empresas.
library;

import 'portfolio_engine.dart';

/// ETFs conhecidos e a classe de cada um.
const etfClasses = {
  'BOVA11': AssetClass.brStocks,
  'BOVV11': AssetClass.brStocks,
  'BOVB11': AssetClass.brStocks,
  'PIBB11': AssetClass.brStocks,
  'BOVX11': AssetClass.brStocks,
  'BOVS11': AssetClass.brStocks,
  'BBOV11': AssetClass.brStocks,
  'NBOV11': AssetClass.brStocks,
  'BRAX11': AssetClass.brStocks,
  'ECOO11': AssetClass.brStocks,
  'ISUS11': AssetClass.brStocks,
  'GOVE11': AssetClass.brStocks,
  'ESGB11': AssetClass.brStocks,
  'FIND11': AssetClass.brStocks,
  'MATB11': AssetClass.brStocks,
  'UTLL11': AssetClass.brStocks,
  'SMAL11': AssetClass.smallCaps,
  'SMAC11': AssetClass.smallCaps,
  'SMAB11': AssetClass.smallCaps,
  'TRIG11': AssetClass.smallCaps,
  'DIVO11': AssetClass.dividends,
  'NDIV11': AssetClass.dividends,
  'BBSD11': AssetClass.dividends,
  'XFIX11': AssetClass.reits,
  'IVVB11': AssetClass.global,
  'SPXI11': AssetClass.global,
  'NASD11': AssetClass.global,
  'WRLD11': AssetClass.global,
  'ACWI11': AssetClass.global,
  'XINA11': AssetClass.global,
  'SPXB11': AssetClass.global,
  'SPYI11': AssetClass.global,
  'TECK11': AssetClass.global,
  'USTK11': AssetClass.global,
  'HTEK11': AssetClass.global,
  'JOGO11': AssetClass.global,
  'GOLD11': AssetClass.global,
  'GLDX11': AssetClass.global,
  'QBTC11': AssetClass.bitcoin,
  'BITH11': AssetClass.bitcoin,
  'HASH11': AssetClass.bitcoin,
  'BITI11': AssetClass.bitcoin,
  'BITC11': AssetClass.bitcoin,
  'ETHE11': AssetClass.bitcoin,
  'QETH11': AssetClass.bitcoin,
  'SOLH11': AssetClass.bitcoin,
  'QSOL11': AssetClass.bitcoin,
  'DEFI11': AssetClass.bitcoin,
  'META11': AssetClass.bitcoin,
};

/// Units de empresas que terminam em 11 mas são ações, não FIIs.
const stockUnits = {
  'TAEE11',
  'KLBN11',
  'SAPR11',
  'SANB11',
  'ALUP11',
  'BPAC11',
  'ENGI11',
  'TIET11',
  'SULA11',
  'IGTI11',
  'CPLE11',
  'BRBI11',
  'AESB11',
};

/// Palpite da classe pelo ticker (o usuário pode trocar).
AssetClass guessAssetClass(String ticker) {
  final t = ticker.trim().toUpperCase();
  final etf = etfClasses[t];
  if (etf != null) return etf;
  if (isBdr(t)) return AssetClass.global;
  if (t.endsWith('11') && !stockUnits.contains(t)) return AssetClass.reits;
  return AssetClass.brStocks;
}

final _shareTicker = RegExp(r'^[A-Z]{4}[3-8]$');

/// Ação de uma empresa (ON, PN ou unit conhecida), não ETF, FII nem BDR.
/// É o que dá para avaliar por Graham e Gordon.
bool isCompanyStock(String ticker) {
  final t = ticker.trim().toUpperCase();
  return _shareTicker.hasMatch(t) || stockUnits.contains(t);
}

final _bdrTicker = RegExp(r'^[A-Z][A-Z0-9]{3}3[1-5]$');

/// BDR de empresa estrangeira (final 31 a 35, como NVDC34).
bool isBdr(String ticker) => _bdrTicker.hasMatch(ticker.trim().toUpperCase());

/// Fundo imobiliário: termina em 11 e não é ETF nem unit de empresa.
bool isFii(String ticker) {
  final t = ticker.trim().toUpperCase();
  return RegExp(r'^[A-Z]{4}11$').hasMatch(t) &&
      !etfClasses.containsKey(t) &&
      !stockUnits.contains(t);
}

/// BDR → ticker da empresa na bolsa americana. Só entram códigos conferidos
/// pelo nome da empresa: as 4 letras do BDR podem ser o ticker de outra
/// (JBSS nos EUA é a John B. Sanfilippo, não a JBS). ADRs que valem várias
/// ações e têm balanço em dólar (Ternium) ficam de fora: preço × ações não
/// daria o valor de mercado.
const _bdrUnderlying = {
  'NVDC34': 'NVDA',
  'AMZO34': 'AMZN',
  'GOGL34': 'GOOGL',
  'GOGL35': 'GOOG',
  'M1TA34': 'META',
  'FBOK34': 'META',
  'A1MD34': 'AMD',
  'ITLC34': 'INTC',
  'DISB34': 'DIS',
  'COCA34': 'KO',
  'PEPB34': 'PEP',
  'MCDC34': 'MCD',
  'JPMC34': 'JPM',
  'BOAC34': 'BAC',
  'VISA34': 'V',
  'MSCD34': 'MA',
  // Classe A: o Yahoo conta as ações da Berkshire em unidades da classe A.
  'BERK34': 'BRK-A',
  'JNJB34': 'JNJ',
  'PFIZ34': 'PFE',
  'WALM34': 'WMT',
  'TSMC34': 'TSM',
  'COWC34': 'COST',
  'HOME34': 'HD',
  'CHVX34': 'CVX',
  'EXXO34': 'XOM',
  'PGCO34': 'PG',
  'UNHH34': 'UNH',
  'ROXO34': 'NU',
  'SBUB34': 'SBUX',
  'U1BE34': 'UBER',
  'IBMB34': 'IBM',
  'CSCO34': 'CSCO',
  'ORCL34': 'ORCL',
  'AVGO34': 'AVGO',
  'ABTT34': 'ABT',
  'AAPL34': 'AAPL',
  'MSFT34': 'MSFT',
  'TSLA34': 'TSLA',
  'NFLX34': 'NFLX',
  'MELI34': 'MELI',
  'BABA34': 'BABA',
  'QCOM34': 'QCOM',
  'ADBE34': 'ADBE',
  'PYPL34': 'PYPL',
  'ASML34': 'ASML',
  'PAGS34': 'PAGS',
  'JBSS32': 'JBS',
  'AURA33': 'AUGO',
  'FDMO34': 'F',
  'NIKE34': 'NKE',
  'INBR32': 'INTR',
  'XPBR31': 'XP',
  'STOC34': 'STNE',
  'MUTC34': 'MU',
  'WFCO34': 'WFC',
  'CTGP34': 'C',
  'BOEI34': 'BA',
  'GSGI34': 'GS',
  'SNEC34': 'SONY',
  'TMCO34': 'TM',
  'CATP34': 'CAT',
  'LILY34': 'LLY',
  'N1VO34': 'NVO',
  'S1PO34': 'SPOT',
  'SSFO34': 'CRM',
  'P2LT34': 'PLTR',
  'C2OI34': 'COIN',
  'GEOO34': 'GE',
  'MRCK34': 'MRK',
  'ABBV34': 'ABBV',
  'VERZ34': 'VZ',
  'ATTB34': 'T',
  'FDXB34': 'FDX',
  'SCHW34': 'SCHW',
  'MSBR34': 'MS',
  'AALL34': 'AAL',
  'MDLZ34': 'MDLZ',
  'AIRB34': 'ABNB',
  'SLBG34': 'SLB',
  'COPH34': 'COP',
  'HONB34': 'HON',
  'TMOS34': 'TMO',
  'BLAK34': 'BLK',
  'AXPB34': 'AXP',
  'CMCS34': 'CMCSA',
  'UPSS34': 'UPS',
  'LMTB34': 'LMT',
  'DEEC34': 'DE',
  'TGTB34': 'TGT',
  'BIIB34': 'BIIB',
  'GILD34': 'GILD',
  'AMGN34': 'AMGN',
  'TEXA34': 'TXN',
};

/// Ticker da empresa na bolsa americana (NVDC34 → NVDA). Nulo se não for
/// BDR ou se a empresa não estiver na tabela.
String? bdrUnderlying(String ticker) =>
    _bdrUnderlying[ticker.trim().toUpperCase()];
