// Which screens are open, top to bottom, and which of them a notification
// must not close under a driver (decision 54).

import 'package:go_router/go_router.dart';

/// Driver screens a notification never pulls the driver out of: a trip
/// under way (and its boarding QR, receipts or incident report), the
/// booking requests, a paper being uploaded or a withdrawal. A link that
/// would switch tab (`go`) waits while one of these is anywhere in the
/// stack; screens that open on top (Documents, the inbox) still open.
const Set<String> driverBusyRoutes = {
  'driverTrip',
  'driverBoardingQr',
  'driverReceipts',
  'driverIncident',
  'driverRequests',
  'driverDocumentUpload',
  'driverWithdraw',
};

/// The names of every route in [config]: the shell's tabs and anything
/// pushed over them, not only the top one.
Set<String> openRouteNames(RouteMatchList config) {
  final names = <String>{};
  void walk(List<RouteMatchBase> matches) {
    for (final match in matches) {
      switch (match) {
        case ShellRouteMatch(:final matches):
          walk(matches);
        case ImperativeRouteMatch(:final matches):
          walk(matches.matches);
        case RouteMatch(:final route):
          if (route case GoRoute(:final name?)) names.add(name);
      }
    }
  }

  walk(config.matches);
  return names;
}

/// Whether a `go` would close a screen in [driverBusyRoutes].
bool driverBusy(Set<String> openRoutes) =>
    openRoutes.any(driverBusyRoutes.contains);
