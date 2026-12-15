import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';

class AttendanceAssignmentSheet extends StatefulWidget {
  const AttendanceAssignmentSheet({
    super.key,
    required this.options,
    required this.promoter,
  });

  final List<({int id, String name})> options;
  final bool promoter;

  @override
  State<AttendanceAssignmentSheet> createState() =>
      _AttendanceAssignmentSheetState();
}

class _AttendanceAssignmentSheetState extends State<AttendanceAssignmentSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final noun = widget.promoter ? 'shop' : 'beat';
    final icon = widget.promoter
        ? Icons.storefront_outlined
        : Icons.route_outlined;
    final filtered = widget.options.where((option) {
      return option.name.toLowerCase().contains(_query) ||
          option.id.toString().contains(_query);
    }).toList();

    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.activeBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: AppColors.activeFg, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mark Present', style: AppTextStyles.caption),
                      const SizedBox(height: 3),
                      Text(
                        'Select your $noun',
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (value) {
                setState(() => _query = value.trim().toLowerCase());
              },
              textInputAction: TextInputAction.search,
              style: AppTextStyles.label,
              decoration: InputDecoration(
                hintText: 'Search by $noun name or ID',
                hintStyle: AppTextStyles.caption,
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Text(
              '${filtered.length} ${noun == 'shop' ? 'shops' : 'beats'}'
              '${_query.isEmpty ? ' assigned to you' : ' found'}',
              style: AppTextStyles.caption,
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No matching ${noun}s. Try another name or ID.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.secondary,
                      ),
                    ),
                  )
                : ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final option = filtered[index];
                      return Material(
                        color: AppColors.card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, option.id),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(icon, size: 22, color: AppColors.activeFg),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '${option.name} · ${option.id}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Icon(
                  widget.promoter
                      ? Icons.camera_alt_outlined
                      : Icons.info_outline,
                  size: 18,
                  color: AppColors.activeFg,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.promoter
                        ? 'Next, take a selfie to complete your attendance.'
                        : 'Tap a beat to submit your attendance with your location.',
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
