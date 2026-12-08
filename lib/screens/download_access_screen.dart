import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/download_access_service.dart';

class DownloadAccessScreen extends StatelessWidget {
  const DownloadAccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = context.watch<DownloadAccessService>();
    final product = access.subscriptionProduct;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Downloads & Noorify Plus')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.download_for_offline_rounded,
            color: AppTheme.emerald,
            size: 64,
          ),
          const SizedBox(height: 14),
          Text(
            'Choose how to unlock downloads',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Subscribe for unlimited downloads, or watch a rewarded ad when you download an individual track.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          Card(
            color: AppTheme.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    product?.title ?? 'Noorify Plus monthly',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product?.price ?? 'Subscription product setup required',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: access.busy || product == null
                        ? null
                        : access.buySubscription,
                    child: Text(
                      access.hasSubscription
                          ? 'Subscription active'
                          : 'Subscribe with ${access.storeName}',
                    ),
                  ),
                  TextButton(
                    onPressed: access.busy ? null : access.restorePurchases,
                    child: const Text('Restore purchases'),
                  ),
                ],
              ),
            ),
          ),
          if (access.statusMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              access.statusMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          ],
          if (access.hasSubscription) ...[
            const SizedBox(height: 12),
            const Text(
              'Noorify Plus is active. Return to the audio list to download.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.emeraldSoft),
            ),
          ],
        ],
      ),
    );
  }
}
