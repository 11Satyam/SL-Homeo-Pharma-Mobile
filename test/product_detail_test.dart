import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:sl_homeo_pharma/models/product.dart';
import 'package:sl_homeo_pharma/pages/product_detail_page.dart';
import 'package:sl_homeo_pharma/pages/product_list_page.dart';
import 'package:sl_homeo_pharma/providers/auth_provider.dart';
import 'package:sl_homeo_pharma/providers/cart_provider.dart';
import 'package:sl_homeo_pharma/providers/product_provider.dart';

Map<String, dynamic> _product({int availableQty = 0}) => {
  'id': 1,
  'name': 'paracetamal 100',
  'sku': 'COF2345',
  'category': 'General',
  'unit': 'box',
  'selling_price': '250000.00',
  'tax_rate': '12.00',
  'price_incl_tax': '280000.00',
  'available_qty': availableQty,
  'tracking': 'quantity',
};

Future<AuthProvider> _signedIn() async {
  FlutterSecureStorage.setMockInitialValues({
    'auth_session': jsonEncode({
      'token': 'test-token',
      'token_type': 'Bearer',
      'user': {
        'id': 1,
        'name': 'Test',
        'email': 't@example.com',
        'mobile': '9876543210',
        'role': 'field_sales',
        'status': 'active',
      },
    }),
  });
  final auth = AuthProvider();
  await auth.restoreSession();
  return auth;
}

void main() {
  testWidgets('opens details from list, loads API and returns quantity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add(request.url.path);
      if (request.url.path == '/api/app/products/1') {
        // Detail endpoint returns fresher stock than the list.
        return http.Response(
          jsonEncode({'data': _product(availableQty: 5)}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [_product()],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        }),
        200,
      );
    });
    final auth = await _signedIn();

    Object? popped;
    await http.runWithClient(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider(create: (_) => ProductProvider()),
            ChangeNotifierProvider(create: (_) => CartProvider()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  popped = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProductListPage(shopId: 4),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Out of stock'), findsOneWidget);
      await tester.tap(find.text('paracetamal 100'));
      await tester.pumpAndSettle();
    }, () => client);

    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(requests, contains('/api/app/products/1'));
    expect(find.text('In stock: 5'), findsOneWidget);
    expect(find.text('COF2345'), findsOneWidget);
    expect(find.text('GST (12%)'), findsOneWidget);
    expect(find.text('+ ₹30000.00'), findsOneWidget);

    // Nothing selected yet, so the confirm button is disabled.
    final confirm = find.ancestor(
      of: find.text('Select Quantity'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
    }
    expect(find.text('₹840000.00'), findsOneWidget);
    await tester.tap(find.text('Add to Order'));
    await tester.pumpAndSettle();

    // Back on the list: detail refresh updated the list entry and selection.
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.text('In stock: 5'), findsOneWidget);
    expect(find.text('3 box added'), findsOneWidget);

    await http.runWithClient(() async {
      await tester.tap(find.text('Add to Order'));
      await tester.pumpAndSettle();
    }, () => client);
    final items = popped as List<Map<String, dynamic>>;
    expect(items.single['id'], 1);
    expect(items.single['qty'], 3);
  });

  testWidgets('shows saved details with retry when API fails', (tester) async {
    final client = MockClient(
      (_) async => http.Response(jsonEncode({'message': 'Server error'}), 500),
    );
    final auth = await _signedIn();

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider(create: (_) => ProductProvider()),
          ],
          child: MaterialApp(
            home: ProductDetailPage(product: Product.fromJson(_product())),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }, () => client);

    expect(find.text('paracetamal 100'), findsOneWidget);
    expect(find.textContaining('Server error'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);
  });
}
