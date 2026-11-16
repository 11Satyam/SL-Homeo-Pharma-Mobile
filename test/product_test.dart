import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:sl_homeo_pharma/models/product.dart';
import 'package:sl_homeo_pharma/pages/product_list_page.dart';
import 'package:sl_homeo_pharma/providers/auth_provider.dart';
import 'package:sl_homeo_pharma/providers/cart_provider.dart';
import 'package:sl_homeo_pharma/providers/product_provider.dart';

Map<String, dynamic> _product(
  int id,
  String name,
  String category, {
  int availableQty = 0,
}) => {
  'id': id,
  'name': name,
  'sku': 'SKU-$id',
  'category': category,
  'unit': 'bottle',
  'selling_price': '195.00',
  'tax_rate': '5.00',
  'price_incl_tax': '204.75',
  'available_qty': availableQty,
  'tracking': 'quantity',
};

Map<String, dynamic> _response(List<Map<String, dynamic>> products) => {
  'data': products,
  'meta': {'current_page': 1, 'last_page': 1, 'total': products.length},
  'filters': {
    'categories': ['Skin Care', 'Diabetes Care'],
  },
};

void main() {
  test('parses products API response', () {
    final result = ProductListResult.fromJson(
      _response([_product(2, 'Acne Cure Drop 30ml', 'Skin Care')]),
    );

    final product = result.products.single;
    expect(product.id, 2);
    expect(product.sellingPrice, 195.0);
    expect(product.taxRate, 5.0);
    expect(product.priceInclTax, 204.75);
    expect(product.tracksStock, isTrue);
    expect(product.inStock, isFalse);
    expect(result.categories, ['Skin Care', 'Diabetes Care']);
    expect(result.hasMore, isFalse);
  });

  testWidgets('loads products, filters by category and returns selection', (
    tester,
  ) async {
    final requests = <Uri>[];
    final authHeaders = <String?>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      authHeaders.add(request.headers['Authorization']);
      final category = request.url.queryParameters['category'];
      final products = [
        if (category != 'Diabetes Care')
          _product(2, 'Acne Cure Drop 30ml', 'Skin Care'),
        _product(
          7,
          'Diabo Cure Drop 30ml',
          'Diabetes Care',
          availableQty: 20,
        ),
      ];
      return http.Response(jsonEncode(_response(products)), 200);
    });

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
    }, () => client);

    expect(requests.first.path, '/api/app/products');
    expect(authHeaders.first, 'Bearer test-token');
    expect(find.text('Acne Cure Drop 30ml'), findsOneWidget);
    expect(find.text('Diabo Cure Drop 30ml'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);
    expect(
      find.text('This product is currently not available'),
      findsOneWidget,
    );
    expect(find.text('₹204.75 / bottle', findRichText: true), findsNWidgets(2));

    await http.runWithClient(() async {
      await tester.tap(find.widgetWithText(ChoiceChip, 'Diabetes Care'));
      await tester.pumpAndSettle();
    }, () => client);

    expect(requests.last.queryParameters['category'], 'Diabetes Care');
    expect(find.text('Acne Cure Drop 30ml'), findsNothing);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await http.runWithClient(() async {
      await tester.tap(find.text('Add to Order'));
      await tester.pumpAndSettle();
    }, () => client);

    final items = popped as List<Map<String, dynamic>>;
    expect(items, hasLength(1));
    expect(items.single['id'], 7);
    expect(items.single['qty'], 2);
    expect(items.single['price'], 204.75);
  });
}
