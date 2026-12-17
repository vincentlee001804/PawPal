/// Pure launch-target builders for the Explore contact actions
/// (FR-EXP-13/14). Kept free of Flutter so the mapping is unit-testable;
/// widgets only call [launchServiceAction].
library;

import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// An actionable contact on a service listing.
enum ServiceAction {
  call,
  whatsapp,
  website,
  social,
  directions,
}

extension ServiceActionLabel on ServiceAction {
  String get label => switch (this) {
        ServiceAction.call => 'Call',
        ServiceAction.whatsapp => 'WhatsApp',
        ServiceAction.website => 'Website',
        ServiceAction.social => 'Social',
        ServiceAction.directions => 'Directions',
      };
}

/// Digits only, dropping a leading '+': '+60 12-555 0110' -> '60125550110'.
String _digits(String value) {
  final d = value.replaceAll(RegExp(r'\D'), '');
  return d;
}

/// The actions this listing actually supports — drives both rendering
/// (FR-EXP-13: hide unavailable) and launching.
List<ServiceAction> availableActions(PetService service) => [
      if (service.phone?.isNotEmpty == true) ServiceAction.call,
      if (service.whatsapp?.isNotEmpty == true) ServiceAction.whatsapp,
      if (service.websiteUrl?.isNotEmpty == true) ServiceAction.website,
      if (service.socialUrl?.isNotEmpty == true) ServiceAction.social,
      ServiceAction.directions, // any listing can be routed to
    ];

/// Launch target for [action]; null should not happen for actions from
/// [availableActions], but the caller treats null as a no-op.
Uri? actionUri(PetService service, ServiceAction action) =>
    switch (action) {
      ServiceAction.call =>
        service.phone == null ? null : Uri.parse('tel:${_digits(service.phone!)}'),
      ServiceAction.whatsapp => service.whatsapp == null
          ? null
          : Uri.parse('https://wa.me/${_digits(service.whatsapp!)}'),
      ServiceAction.website =>
        service.websiteUrl == null ? null : Uri.parse(service.websiteUrl!),
      ServiceAction.social =>
        service.socialUrl == null ? null : Uri.parse(service.socialUrl!),
      ServiceAction.directions => directionsUri(service),
    };

/// FR-EXP-14: open an external map app at the listing. Coordinates when
/// present, otherwise a geo query on the street address.
Uri directionsUri(PetService service) {
  if (service.hasCoordinates) {
    final lat = service.latitude!.toStringAsFixed(6);
    final lng = service.longitude!.toStringAsFixed(6);
    return Uri.parse('geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(service.name)})');
  }
  return Uri.parse(
      'geo:0,0?q=${Uri.encodeComponent('${service.name}, ${service.address}')}');
}

/// Launches [action] in the right external app. Failures are swallowed:
/// an action that cannot open (no dialer, no maps) must not crash the
/// directory; the widget layer may surface a snackbar instead.
Future<bool> launchServiceAction(PetService service, ServiceAction action) async {
  final uri = actionUri(service, action);
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
