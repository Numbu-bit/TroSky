import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/fleet_app.dart';
import 'app/web_session.dart';

void main() {
  runApp(
    ProviderScope(overrides: webSessionOverrides(), child: const FleetApp()),
  );
}
