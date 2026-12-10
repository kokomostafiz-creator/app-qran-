import 'package:flutter/material.dart';

import '../l10n.dart';

/// Shows the "coming soon" message for features that are not built yet.
void comingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.tr('coming_soon'))));
}
