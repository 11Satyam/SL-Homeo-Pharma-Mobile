import 'package:flutter_test/flutter_test.dart';
import 'package:sl_homeo_pharma/core/discount.dart';

void main() {
  test('applies a product discount without a negative price', () {
    final quote = PriceQuote(originalUnit: 1000, percent: 10, quantity: 2);

    expect(quote.discountPerUnit, 100);
    expect(quote.finalUnit, 900);
    expect(quote.discountAmount, 200);
    expect(quote.subtotalBefore, 2000);
    expect(quote.lineTotal, 1800);
  });

  test('rejects discounts outside 0 to 100 and allows decimals', () {
    expect(PriceQuote.parsePercent(''), 0);
    expect(PriceQuote.parsePercent('12.5'), 12.5);
    expect(PriceQuote.parsePercent('100'), 100);
    expect(PriceQuote.parsePercent('-1'), isNull);
    expect(PriceQuote.parsePercent('100.01'), isNull);
    expect(PriceQuote.parsePercent('abc'), isNull);
  });

  test('inclusive unit uses the API selling price and tax rate', () {
    expect(inclusiveUnit(250000, 12), 280000);
    expect(inclusiveUnit(195, 5), 204.75);
  });
}
