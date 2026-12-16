import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/presentation/providers/new_shop_providers.dart';

class NewShopReview extends ConsumerWidget {
  const NewShopReview({
    super.key,
    required this.request,
    required this.beatName,
  });

  final NewShopRequest request;
  final String beatName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = request.draft;
    final submission = ref.watch(newShopSubmissionProvider);
    return PopScope(
      canPop: !submission.isLoading,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Review new shop',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.activeFg,
                ),
                title: Text(draft.name),
                subtitle: const Text('Shop name'),
              ),
              if (draft.mobileNo.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(draft.mobileNo),
                  subtitle: const Text('Contact number'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(draft.contactPerson),
                subtitle: const Text('Contact person'),
              ),
              if (draft.address.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(draft.address),
                  subtitle: const Text('Address'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.route_outlined),
                title: Text(beatName),
                subtitle: const Text('Beat'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.my_location),
                title: Text(
                  '${request.latitude.toStringAsFixed(6)}, ${request.longitude.toStringAsFixed(6)}',
                ),
                subtitle: const Text('Shop location'),
              ),
              const SizedBox(height: 20),
              if (submission.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    submission.error is AppException
                        ? (submission.error as AppException).message
                        : 'Unable to submit the shop request. Please try again.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton.icon(
                key: const ValueKey('submit-new-shop'),
                onPressed: submission.isLoading
                    ? null
                    : () async {
                        final saved = await ref
                            .read(newShopSubmissionProvider.notifier)
                            .submit(request);
                        if (saved && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                icon: submission.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  submission.isLoading ? 'Submitting…' : 'Submit request',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: submission.isLoading
                    ? null
                    : () => Navigator.pop(context),
                child: const Text('Back to editing'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
