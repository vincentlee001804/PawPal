import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/domain/service_actions.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_contact_actions.dart';

PetService service({
  String? phone,
  String? whatsapp,
  String? websiteUrl,
  String? socialUrl,
  double? latitude,
  double? longitude,
}) =>
    PetService(
      id: 's1',
      name: 'Kuching Animal Care Centre',
      categoryName: 'Veterinary Clinics',
      town: 'Kuching',
      address: 'Lot 212, Jalan Padungan',
      phone: phone,
      whatsapp: whatsapp,
      websiteUrl: websiteUrl,
      socialUrl: socialUrl,
      latitude: latitude,
      longitude: longitude,
    );

void main() {
  group('actionUri (FR-EXP-13/14)', () {
    test('call strips to digits after tel:', () {
      final uri = actionUri(
          service(phone: '+60 82-555 010'), ServiceAction.call);
      expect(uri.toString(), 'tel:6082555010');
    });

    test('whatsapp becomes a wa.me link with digits only', () {
      final uri = actionUri(
          service(whatsapp: '+60 12-555 0110'), ServiceAction.whatsapp);
      expect(uri.toString(), 'https://wa.me/60125550110');
    });

    test('website and social pass through', () {
      expect(
        actionUri(service(websiteUrl: 'https://pawmart.example.com'),
                ServiceAction.website)
            .toString(),
        'https://pawmart.example.com',
      );
      expect(
        actionUri(
                service(
                    socialUrl:
                        'https://instagram.com/fluffytailskch.example'),
                ServiceAction.social)
            .toString(),
        'https://instagram.com/fluffytailskch.example',
      );
    });

    test('directions use coordinates when present, else address query',
        () {
      final geo = actionUri(
          service(latitude: 1.5538, longitude: 110.3599),
          ServiceAction.directions);
      expect(geo.toString(),
          contains('geo:1.553800,110.359900?q=1.553800,110.359900'));

      final byAddress = actionUri(service(), ServiceAction.directions);
      expect(byAddress.toString(),
          contains('geo:0,0?q=Kuching%20Animal%20Care%20Centre'));
    });

    test('unavailable actions have no URI', () {
      expect(actionUri(service(), ServiceAction.call), isNull);
      expect(actionUri(service(), ServiceAction.website), isNull);
    });
  });

  group('availableActions (FR-EXP-13: hide unavailable)', () {
    test('only data-backed actions are listed; directions always are',
        () {
      final sparse = availableActions(service(phone: '082-555010'));
      expect(sparse,
          [ServiceAction.call, ServiceAction.directions]);

      final full = availableActions(service(
        phone: 'x',
        whatsapp: 'y',
        websiteUrl: 'https://a.example',
        socialUrl: 'https://b.example',
      ));
      expect(full, [
        ServiceAction.call,
        ServiceAction.whatsapp,
        ServiceAction.website,
        ServiceAction.social,
        ServiceAction.directions,
      ]);
    });
  });

  testWidgets('actions row renders exactly the available actions',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ServiceContactActions(
          service: service(
            phone: '082-555010',
            websiteUrl: 'https://a.example',
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('Website'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('Social'), findsNothing);
  });
}
