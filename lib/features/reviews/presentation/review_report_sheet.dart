import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';

Future<bool?> showVisitorReviewReportSheet(
  BuildContext context, {
  required String reviewId,
  ReviewSource? source,
}) => showWayFloGlassSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => ReviewReportSheet(reviewId: reviewId, source: source),
);

class ReviewReportSheet extends StatefulWidget {
  const ReviewReportSheet({super.key, required this.reviewId, this.source});
  final String reviewId;
  final ReviewSource? source;
  @override
  State<ReviewReportSheet> createState() => _ReviewReportSheetState();
}

class _ReviewReportSheetState extends State<ReviewReportSheet> {
  final _note = TextEditingController();
  String? _reason, _error;
  bool _sending = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || _reason == null || widget.reviewId.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await (widget.source ?? AppDependencies.reviews).report(
        widget.reviewId,
        reason: _reason!,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AppException
              ? error.message
              : 'Chưa gửi được báo cáo. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SheetScrollContent(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          header: [
            Text(
              'Báo cáo đánh giá',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
          ],
          children: [
            const Text('Nội dung nào chưa phù hợp?'),
            const SizedBox(height: 12),
            for (final item in const [
              ('SPAM', 'Spam'),
              ('OFFENSIVE', 'Nội dung không phù hợp'),
              ('FALSE_INFO', 'Thông tin sai sự thật'),
              ('IRRELEVANT', 'Không liên quan'),
              ('OTHER', 'Khác'),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _reason == item.$1
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(item.$2),
                selected: _reason == item.$1,
                onTap: _sending
                    ? null
                    : () => setState(() => _reason = item.$1),
              ),
            TrimmedInput(
              child: TextField(
                controller: _note,
                enabled: !_sending,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                decoration: const InputDecoration(
                  hintText: 'Bổ sung thông tin (tùy chọn)',
                ),
              ),
            ),
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _sending || _reason == null ? null : _send,
              child: Text(_sending ? 'Đang gửi…' : 'Gửi báo cáo'),
            ),
            TextButton(
              onPressed: _sending ? null : () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
          ],
        ),
      ),
    ),
  );
}
