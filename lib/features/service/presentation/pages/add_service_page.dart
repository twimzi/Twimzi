import 'package:flutter/material.dart';

import 'create_service_page.dart';

/// Backwards-compatible entry point for the live service creation flow.
class AddServicePage extends StatelessWidget {
  const AddServicePage({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context) {
    return CreateServicePage(businessId: businessId);
  }
}
