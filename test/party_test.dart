import 'package:flutter_test/flutter_test.dart';

import 'package:sl_homeo_pharma/models/party.dart';

void main() {
  test('parses parties API response', () {
    final result = PartyListResult.fromJson({
      'data': [
        {
          'id': 1,
          'name': 'ABC medical store',
          'owner': 'test owner',
          'phone': '8960443185',
          'area': 'lucknow',
          'address': 'Bargwan ,chopan sonbhadra',
          'credit_limit': '1000.00',
          'payment_terms_days': 15,
        },
      ],
      'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
    });

    expect(result.parties, hasLength(1));
    final party = result.parties.single;
    expect(party.id, 1);
    expect(party.name, 'ABC medical store');
    expect(party.phone, '8960443185');
    expect(party.creditLimit, 1000.0);
    expect(party.paymentTermsDays, 15);
    expect(result.hasMore, isFalse);
  });
}
