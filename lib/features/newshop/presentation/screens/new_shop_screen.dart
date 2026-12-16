import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/features/newshop/presentation/providers/new_shop_form_provider.dart';
import 'package:jivodsr/features/newshop/presentation/providers/new_shop_providers.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/presentation/widgets/new_shop_review.dart';

class NewShopScreen extends ConsumerStatefulWidget {
  const NewShopScreen({super.key});

  @override
  ConsumerState<NewShopScreen> createState() => _NewShopScreenState();
}

class _NewShopScreenState extends ConsumerState<NewShopScreen> {
  final _formKey = GlobalKey<FormState>();
  Position? _position;
  bool _locating = false;
  String? _locationError;

  Future<bool> _captureLocation() async {
    if (_locating) return false;
    setState(() {
      _locating = true;
      _locationError = null;
      _position = null;
    });
    try {
      final position = await ref.read(newShopLocationProvider)();
      if (!mounted) return false;
      setState(() => _position = position);
      return true;
    } catch (error) {
      if (mounted) {
        setState(
          () => _locationError = error is AppException
              ? error.message
              : error is Exception
              ? error.toString().replaceFirst('Exception: ', '')
              : 'Unable to get your location. Please try again.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _review() async {
    if (_locating) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (_position == null && !await _captureLocation()) return;
    if (!mounted || !(_formKey.currentState?.validate() ?? false)) return;
    final draft = ref.read(newShopFormProvider).trimmed;
    final beat = ref
        .read(newShopBeatsProvider)
        .asData
        ?.value
        .where((beat) => beat.id == draft.beatId)
        .firstOrNull;
    if (beat == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an available beat.')),
      );
      return;
    }
    ref.invalidate(newShopSubmissionProvider);
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => NewShopReview(
        request: NewShopRequest(
          draft: draft,
          latitude: _position!.latitude,
          longitude: _position!.longitude,
          beatId: beat.id,
        ),
        beatName: beat.name,
      ),
    );
    if (!mounted || submitted != true) return;
    ref.read(newShopFormProvider.notifier).clear();
    Navigator.pop(context, true);
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    filled: true,
    fillColor: AppColors.card,
  );

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(newShopFormProvider);
    final controller = ref.read(newShopFormProvider.notifier);
    final beats = ref.watch(newShopBeatsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('New Shop')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.add_business_outlined,
                      size: 44,
                      color: AppColors.activeFg,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Shop details',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter the details of the shop you want to add.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      key: const ValueKey('new-shop-name'),
                      initialValue: draft.name,
                      onChanged: controller.updateName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(
                        'Shop name *',
                        Icons.storefront_outlined,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the shop name'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const ValueKey('new-shop-contact'),
                      initialValue: draft.contactPerson,
                      onChanged: controller.updateContactPerson,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(
                        'Contact person *',
                        Icons.person_outline,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the contact person'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const ValueKey('new-shop-mobile'),
                      initialValue: draft.mobileNo,
                      onChanged: controller.updateMobileNo,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(
                        'Contact number *',
                        Icons.phone_outlined,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the contact number'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const ValueKey('new-shop-address'),
                      initialValue: draft.address,
                      onChanged: controller.updateAddress,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 5,
                      decoration: _decoration(
                        'Address *',
                        Icons.location_on_outlined,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the shop address'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    beats.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            error is AppException
                                ? error.message
                                : 'Unable to load beats.',
                          ),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(newShopBeatsProvider),
                            child: const Text('Retry beats'),
                          ),
                        ],
                      ),
                      data: (options) => options.isEmpty
                          ? const Text('No beats are assigned to you.')
                          : DropdownButtonFormField<int>(
                              key: const ValueKey('new-shop-beat'),
                              initialValue:
                                  options.any((beat) => beat.id == draft.beatId)
                                  ? draft.beatId
                                  : null,
                              isExpanded: true,
                              decoration: _decoration(
                                'Beat *',
                                Icons.route_outlined,
                              ),
                              items: options
                                  .map(
                                    (beat) => DropdownMenuItem(
                                      value: beat.id,
                                      child: Text(
                                        beat.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (id) {
                                if (id != null) controller.updateBeat(id);
                              },
                              validator: (value) =>
                                  value == null ? 'Select a beat' : null,
                            ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Shop location',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _position == null
                                  ? 'Capture location while you are at the shop.'
                                  : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}',
                            ),
                            if (_locationError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _locationError!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            TextButton.icon(
                              key: const ValueKey('new-shop-location'),
                              onPressed: _locating ? null : _captureLocation,
                              icon: _locating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.my_location),
                              label: Text(
                                _locating
                                    ? 'Getting location…'
                                    : _position == null
                                    ? 'Use current location'
                                    : 'Refresh location',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      key: const ValueKey('review-new-shop'),
                      onPressed: _locating ? null : _review,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Review shop'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
