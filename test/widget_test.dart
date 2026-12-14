import 'package:book_store/data/sample_books.dart';
import 'package:book_store/models/app_user.dart';
import 'package:book_store/models/book.dart';
import 'package:book_store/models/book_order.dart';
import 'package:book_store/models/parse.dart';
import 'package:book_store/providers/book_provider.dart';
import 'package:book_store/screens/orders/order_card.dart';
import 'package:book_store/screens/profile/help_screen.dart';
import 'package:book_store/screens/setup_error_screen.dart';
import 'package:book_store/services/db.dart';
import 'package:book_store/services/order_service.dart';
import 'package:book_store/utils/helpers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Defensive Firestore parsers', () {
    test('parse numeric, text, bool, date, and list values safely', () {
      expect(toDouble(12), 12.0);
      expect(toDouble('19.5'), 19.5);
      expect(toDouble(null), 0.0);

      expect(toInt(7.9), 7);
      expect(toInt('42'), 42);
      expect(toInt('bad'), 0);

      expect(toText(123), '123');
      expect(toText(null), '');

      expect(toBool(true), isTrue);
      expect(toBool('true'), isFalse);

      final now = DateTime(2026, 5, 10, 14, 30);
      expect(toDate(Timestamp.fromDate(now)), now);
      expect(toDate(now), now);
      expect(toDate(now.millisecondsSinceEpoch), now);
      expect(toDate('2026-05-10T14:30:00'), now);

      expect(
        toMapList([
          {'a': 1},
          'ignore',
          {'b': 'two'},
        ]),
        [
          {'a': 1},
          {'b': 'two'},
        ],
      );
    });
  });

  group('Helpers & formatting', () {
    test('formatPrice formats currency with commas', () {
      expect(formatPrice(1250), 'Rs. 1,250');
      expect(formatPrice(950), 'Rs. 950');
      expect(formatPrice(0), 'Rs. 0');
    });

    test('validators check email, password, and phone', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('not-an-email'), isNotNull);
      expect(validateEmail('reader@paperandink.pk'), isNull);

      expect(validatePassword('12345'), isNotNull);
      expect(validatePassword('123456'), isNull);

      expect(validatePhone('123'), isNotNull);
      expect(validatePhone('03001234567'), isNull);
    });

    test('initials extracts up to 2 uppercase letters', () {
      expect(initials('Ali Khan'), 'AK');
      expect(initials('Aftab'), 'A');
      expect(initials(''), '?');
    });
  });

  group('Models & order calculations', () {
    test('OrderService calculates free shipping threshold accurately', () {
      expect(OrderService.shippingFor(0), 0);
      expect(OrderService.shippingFor(2999), OrderService.shippingFee);
      expect(OrderService.shippingFor(3000), 0);
      expect(OrderService.shippingFor(4500), 0);
    });

    test('Book editable map and stock status', () {
      final book = Book(
        id: 'b1',
        title: '1984',
        author: 'George Orwell',
        genre: 'Classics',
        description: 'Dystopian novel',
        coverUrl: '',
        language: 'English',
        price: 1250,
        rating: 4.8,
        ratingCount: 10,
        soldCount: 50,
        stock: 3,
        pages: 328,
        isBestseller: true,
        releaseDate: DateTime(1949, 6, 8),
        createdAt: DateTime(2026, 1, 1),
      );
      expect(book.inStock, isTrue);
      expect(book.toEditableMap()['titleLower'], '1984');
    });

    test('OrderStatus active check, normalize, and error messages', () {
      expect(OrderStatus.isActive(OrderStatus.placed), isTrue);
      expect(OrderStatus.isActive(OrderStatus.shipped), isTrue);
      expect(OrderStatus.isActive(OrderStatus.delivered), isFalse);
      expect(OrderStatus.isActive(OrderStatus.cancelled), isFalse);

      expect(OrderStatus.normalize('placed'), OrderStatus.placed);
      expect(
        OrderStatus.normalize('out_for_delivery'),
        OrderStatus.outForDelivery,
      );
      expect(OrderStatus.normalize(''), OrderStatus.placed);

      final permErr = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      expect(isPermissionError(permErr), isTrue);
      expect(
        streamErrorMessage(permErr, admin: true),
        contains('role "admin"'),
      );
      expect(
        streamErrorMessage(Exception('other')),
        contains('Could not load'),
      );

      const addr = Address(
        id: '1',
        label: 'Home',
        fullName: 'Ali',
        phone: '03001234567',
        line: 'Street 4, Gulshan',
        city: 'Karachi',
        isDefault: true,
      );
      expect(addr.oneLine, 'Street 4, Gulshan, Karachi');
    });
  });

  group('Widget smoke tests', () {
    testWidgets('SetupErrorApp displays instructions clearly', (tester) async {
      await tester.pumpWidget(const SetupErrorApp(message: 'Missing config'));
      expect(find.text('Firebase is not connected yet'), findsOneWidget);
      expect(find.text('Missing config'), findsOneWidget);
    });

    testWidgets('HelpScreen shows guide steps and FAQs', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HelpScreen()));
      expect(find.text('Help & FAQs'), findsOneWidget);
      expect(find.text('How it works'), findsOneWidget);
      expect(find.text('1. Find a book'), findsOneWidget);
    });

    testWidgets('OrderCard renders safely even with empty items', (
      tester,
    ) async {
      final emptyOrder = BookOrder(
        id: 'ord123456',
        userId: 'u1',
        userName: 'Reader',
        userEmail: 'reader@paperandink.pk',
        items: const [],
        subtotal: 0,
        shipping: 0,
        total: 0,
        address: const Address(
          id: 'a1',
          label: 'Home',
          fullName: 'Reader',
          phone: '03001234567',
          line: 'Street 1',
          city: 'Karachi',
          isDefault: true,
        ),
        paymentMethod: 'Cash on Delivery',
        status: OrderStatus.placed,
        history: const [],
        createdAt: DateTime(2026, 12, 12),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderCard(
              order: emptyOrder,
              showCustomer: true,
              onTap: () {},
            ),
          ),
        ),
      );
      expect(find.text('Order #ORD123'), findsOneWidget);
      expect(find.text('Order items'), findsOneWidget);
    });
  });

  group('Catalog data & filters', () {
    test('sampleBooks contains 30 unique valid books', () {
      expect(sampleBooks.length, 30);
      final ids = sampleBooks.map((b) => b['id'] as String).toSet();
      expect(ids.length, 30);
      for (final b in sampleBooks) {
        expect((b['title'] as String).trim(), isNotEmpty);
        expect((b['author'] as String).trim(), isNotEmpty);
        expect((b['genre'] as String).trim(), isNotEmpty);
        expect((b['price'] as num) > 0, isTrue);
        expect((b['stock'] as num) >= 0, isTrue);
        expect((b['description'] as String).trim(), isNotEmpty);
      }
    });

    test('PriceFilter matches expected ranges', () {
      expect(PriceFilter.all.matches(500), isTrue);
      expect(PriceFilter.under1500.matches(1499), isTrue);
      expect(PriceFilter.under1500.matches(1500), isFalse);
      expect(PriceFilter.mid1500To2500.matches(1500), isTrue);
      expect(PriceFilter.mid1500To2500.matches(2500), isTrue);
      expect(PriceFilter.above2500.matches(2501), isTrue);
      expect(PriceFilter.above2500.matches(2500), isFalse);
    });
  });
}
