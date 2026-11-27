// Renders every screen, sheet and dialog at phone and tablet sizes (portrait,
// landscape, keyboard open, large text) against mocked API data and fails on
// any layout error such as a RenderFlex overflow.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'package:sl_homeo_pharma/core/theme.dart';
import 'package:sl_homeo_pharma/models/product.dart';
import 'package:sl_homeo_pharma/pages/add_party_page.dart';
import 'package:sl_homeo_pharma/pages/attendance_page.dart';
import 'package:sl_homeo_pharma/pages/collection_expense_page.dart';
import 'package:sl_homeo_pharma/pages/collection_history_page.dart';
import 'package:sl_homeo_pharma/pages/expense_detail_page.dart';
import 'package:sl_homeo_pharma/pages/expense_form_page.dart';
import 'package:sl_homeo_pharma/pages/expense_history_page.dart';
import 'package:sl_homeo_pharma/pages/expense_page.dart';
import 'package:sl_homeo_pharma/pages/field_shell.dart';
import 'package:sl_homeo_pharma/pages/login_page.dart';
import 'package:sl_homeo_pharma/pages/new_order_page.dart';
import 'package:sl_homeo_pharma/pages/order_detail_page.dart';
import 'package:sl_homeo_pharma/pages/product_detail_page.dart';
import 'package:sl_homeo_pharma/pages/product_list_page.dart';
import 'package:sl_homeo_pharma/pages/route_page.dart';
import 'package:sl_homeo_pharma/pages/splash_page.dart';
import 'package:sl_homeo_pharma/providers/attendance_provider.dart';
import 'package:sl_homeo_pharma/providers/auth_provider.dart';
import 'package:sl_homeo_pharma/providers/cart_provider.dart';
import 'package:sl_homeo_pharma/providers/collection_history_provider.dart';
import 'package:sl_homeo_pharma/providers/collection_provider.dart';
import 'package:sl_homeo_pharma/providers/dashboard_provider.dart';
import 'package:sl_homeo_pharma/providers/expense_category_provider.dart';
import 'package:sl_homeo_pharma/providers/expense_history_provider.dart';
import 'package:sl_homeo_pharma/providers/expense_provider.dart';
import 'package:sl_homeo_pharma/providers/order_list_provider.dart';
import 'package:sl_homeo_pharma/providers/party_provider.dart';
import 'package:sl_homeo_pharma/providers/product_provider.dart';

import 'support/api_fixtures.dart';

class _Device {
  const _Device(
    this.name,
    this.width,
    this.height, {
    this.keyboard = false,
    this.textScale = 1.0,
  });

  final String name;
  final double width;
  final double height;
  final bool keyboard;
  final double textScale;

  @override
  String toString() => '$name ${width.toInt()}x${height.toInt()}';
}

const _devices = [
  // Phones (portrait).
  _Device('phone-xs', 320, 568),
  _Device('phone-s', 360, 640),
  _Device('phone-m', 375, 667),
  _Device('phone-l', 390, 844),
  _Device('phone-xl', 414, 896),
  _Device('phone-max', 430, 932),
  // Accessibility: larger system font on a small phone.
  _Device('phone-s-text130', 360, 640, textScale: 1.3),
  // Keyboard open on a small phone.
  _Device('phone-s-keyboard', 360, 640, keyboard: true),
  // Tablets (portrait).
  _Device('tablet-7in', 600, 960),
  _Device('tablet-8in', 768, 1024),
  _Device('tablet-10in', 800, 1280),
  _Device('tablet-13in', 1024, 1366),
  // Landscape.
  _Device('phone-land', 640, 360),
  _Device('phone-max-land', 932, 430),
  _Device('tablet-land', 1280, 800),
  _Device('tablet-13in-land', 1366, 1024),
];

class _Screen {
  const _Screen(this.name, this.build, {this.prepare, this.interact});

  final String name;
  final Widget Function() build;

  /// Loads provider data the screen reads but does not fetch itself.
  final Future<void> Function(BuildContext context)? prepare;

  /// Opens a sheet/dialog/tab after the screen is shown.
  final Future<void> Function(WidgetTester tester)? interact;
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await _settle(tester);
}

Future<void> _tapFirst(WidgetTester tester, Finder finder) async {
  // Lazily built lists only contain what is on screen, so scroll to find it.
  final scrollables = find.byType(Scrollable);
  for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
    if (scrollables.evaluate().isEmpty) break;
    await tester.drag(scrollables.last, const Offset(0, -200));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets, reason: 'interaction target missing');
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first, warnIfMissed: false);
  await _settle(tester);
}

final _screens = <_Screen>[
  _Screen('Splash', () => const SplashPage()),
  _Screen('Login', () => const LoginPage()),
  _Screen('Shell: Dashboard', () => const FieldShell()),
  _Screen(
    'Shell: Orders',
    () => const FieldShell(),
    interact: (t) => _tapTab(t, 'Orders'),
  ),
  _Screen(
    'Shell: Party',
    () => const FieldShell(),
    interact: (t) => _tapTab(t, 'Party'),
  ),
  _Screen(
    'Shell: Party detail sheet',
    () => const FieldShell(),
    interact: (t) async {
      await _tapTab(t, 'Party');
      await _tapFirst(t, find.text(longShop));
    },
  ),
  _Screen(
    'Shell: More',
    () => const FieldShell(),
    interact: (t) => _tapTab(t, 'More'),
  ),
  _Screen(
    'Shell: Logout dialog',
    () => const FieldShell(),
    interact: (t) async {
      await _tapTab(t, 'More');
      await _tapFirst(t, find.text('Logout'));
    },
  ),
  _Screen('New order (empty)', () => const NewOrderPage()),
  _Screen(
    'New order: party picker',
    () => const NewOrderPage(),
    interact: (t) => _tapFirst(t, find.text('Tap to select party')),
  ),
  _Screen(
    'New order (party + cart)',
    () => const NewOrderPage(),
    interact: (t) async {
      await _tapFirst(t, find.text('Tap to select party'));
      await _tapFirst(t, find.text(longShop));
    },
  ),
  _Screen('Product list', () => const ProductListPage(shopId: 1)),
  _Screen(
    'Product list: selection sheet',
    () => const ProductListPage(shopId: 1),
    interact: (t) async {
      await _tapFirst(t, find.byIcon(Icons.add_rounded));
      await _tapFirst(t, find.text('View'));
    },
  ),
  _Screen(
    'Product detail',
    () => ProductDetailPage(
      product: Product.fromJson({
        'id': 1,
        'name': longProduct,
        'sku': 'SLH-GZP-200',
        'category': 'Neck Pain / Cervical Spondylitis',
        'unit': 'bottle',
        'selling_price': '250000.00',
        'tax_rate': '12.00',
        'price_incl_tax': '280000.00',
        'available_qty': 0,
        'tracking': 'quantity',
      }),
      initialQuantity: 1200,
    ),
  ),
  _Screen(
    'Order detail',
    () => const OrderDetailPage(orderId: 1),
    prepare: (context) {
      final auth = context.read<AuthProvider>();
      return context.read<OrderListProvider>().fetch(token: auth.token!);
    },
  ),
  _Screen('Attendance', () => const AttendancePage()),
  _Screen('Collection / Expense', () => const CollectionExpensePage()),
  _Screen('Collection history', () => const CollectionHistoryPage()),
  _Screen(
    'Collection detail sheet',
    () => const CollectionHistoryPage(),
    interact: (t) => _tapFirst(t, find.text(longShop)),
  ),
  _Screen('Expense', () => const ExpensePage()),
  _Screen('Expense form', () => const ExpenseFormPage()),
  _Screen('Expense history', () => const ExpenseHistoryPage()),
  _Screen(
    'Expense detail',
    () => const ExpenseDetailPage(expenseId: 1),
    prepare: (context) {
      final auth = context.read<AuthProvider>();
      return context.read<ExpenseHistoryProvider>().fetch(token: auth.token!);
    },
  ),
  _Screen('Add party', () => const AddPartyPage()),
  _Screen('Route', () => const RoutePage()),
];

/// Pumps frames without waiting for indeterminate animations to stop.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

bool _isLayoutError(FlutterErrorDetails details) {
  final text = details.exceptionAsString();
  return text.contains('overflowed') ||
      text.contains('RenderBox was not laid out') ||
      text.contains('unbounded') ||
      text.contains('BoxConstraints forces an infinite') ||
      text.contains('has no size') ||
      text.contains('Incorrect use of ParentDataWidget');
}

/// One line per error: the message and the widget that caused it.
String _summarize(FlutterErrorDetails details) {
  final message = details.exceptionAsString().split('\n').first;
  final full = details.toString();
  final match = RegExp(r'file:///[^\s]*/lib/([^\s:]+:\d+)').firstMatch(full);
  return '$message${match == null ? '' : '  <- lib/${match.group(1)}'}';
}

/// Widget tests render text with a box-per-glyph test font that is far wider
/// than Roboto. Load the real fonts from the Flutter SDK so measured text
/// widths match a device.
///
/// Set AUDIT_WIDE_FONT=1 to keep the wide test font as a worst-case stress
/// test (wide custom device fonts, long translations).
Future<void> _loadRealFonts() async {
  if (Platform.environment['AUDIT_WIDE_FONT'] == '1') return;
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final name in files) {
      final file = File('${dir.path}/$name');
      if (!file.existsSync()) continue;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-light.ttf',
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

void main() {
  setUpAll(_loadRealFonts);

  for (final screen in _screens) {
    group(screen.name, () {
      for (final device in _devices) {
        testWidgets('$device', (tester) async {
          FlutterSecureStorage.setMockInitialValues({
            'auth_session': jsonEncode(loginSession()),
          });
          const dpr = 2.0;
          tester.view.devicePixelRatio = dpr;
          tester.view.physicalSize = Size(
            device.width * dpr,
            device.height * dpr,
          );
          tester.view.padding = FakeViewPadding(
            top: 24 * dpr,
            bottom: (device.width > device.height ? 0 : 16) * dpr,
          );
          if (device.keyboard) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 300 * dpr);
          }
          tester.platformDispatcher.textScaleFactorTestValue = device.textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final errors = <String>[];
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            if (_isLayoutError(details)) {
              errors.add(_summarize(details));
            } else {
              previous?.call(details);
            }
          };

          try {
            await http.runWithClient(() async {
              final auth = AuthProvider();
              await auth.restoreSession();
              await tester.pumpWidget(
                MultiProvider(
                  providers: [
                    ChangeNotifierProvider.value(value: auth),
                    ChangeNotifierProvider(create: (_) => AttendanceProvider()),
                    ChangeNotifierProvider(create: (_) => DashboardProvider()),
                    ChangeNotifierProvider(create: (_) => PartyProvider()),
                    ChangeNotifierProvider(create: (_) => ProductProvider()),
                    ChangeNotifierProvider(create: (_) => CartProvider()),
                    ChangeNotifierProvider(create: (_) => CollectionProvider()),
                    ChangeNotifierProvider(
                      create: (_) => CollectionHistoryProvider(),
                    ),
                    ChangeNotifierProvider(create: (_) => ExpenseProvider()),
                    ChangeNotifierProvider(
                      create: (_) => ExpenseCategoryProvider(),
                    ),
                    ChangeNotifierProvider(
                      create: (_) => ExpenseHistoryProvider(),
                    ),
                    ChangeNotifierProvider(create: (_) => OrderListProvider()),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.light,
                    home: Builder(
                      builder: (context) {
                        return _Loader(
                          prepare: screen.prepare,
                          child: screen.build(),
                        );
                      },
                    ),
                  ),
                ),
              );
              await _settle(tester);
              if (screen.interact != null) await screen.interact!(tester);
              await _settle(tester);
              // Let pending timers (splash, debounce) finish inside the zone.
              await tester.pump(const Duration(seconds: 4));
              await _settle(tester);
            }, fixtureClient);
          } finally {
            FlutterError.onError = previous;
          }

          final unique = errors.toSet().toList();
          if (unique.isNotEmpty) {
            File('build/responsive_audit.txt').writeAsStringSync(
              '${screen.name} | $device\n'
              '${unique.map((e) => '  $e\n').join()}',
              mode: FileMode.append,
            );
          }
          expect(
            unique,
            isEmpty,
            reason: '${screen.name} @ $device\n  ${unique.join('\n  ')}',
          );
        });
      }
    });
  }
}

/// Runs [prepare] once before showing [child].
class _Loader extends StatefulWidget {
  const _Loader({required this.prepare, required this.child});

  final Future<void> Function(BuildContext context)? prepare;
  final Widget child;

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  late bool ready = widget.prepare == null;

  @override
  void initState() {
    super.initState();
    if (!ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await widget.prepare!(context);
        if (mounted) setState(() => ready = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      ready ? widget.child : const SizedBox.shrink();
}

