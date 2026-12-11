import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/localization/strings.dart';
import '../core/widgets/app_logo.dart';

/// Shown only while local preferences and SQLite are opening, with no timer.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 144),
                const SizedBox(height: 24),
                Text(
                  appName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(tagline),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                if (onRetry == null) ...[
                  SizedBox(
                    width: 112,
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(4),
                      semanticsLabel: context.tr('Opening your calculators…'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('Opening your calculators…'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: Text(context.tr('Works offline'))),
                    ],
                  ),
                ] else ...[
                  Text(
                    context.tr(
                      'Your local data could not be opened. Please free device storage and retry.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(context.tr('Retry')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
