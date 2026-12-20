import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';

/// Image attachments on a record (FR-FILE-08; documents deferred).
/// Camera or gallery, validated and compressed before upload (FR-FILE-03/05).
class AttachmentSection extends ConsumerStatefulWidget {
  const AttachmentSection({
    super.key,
    required this.recordType,
    required this.recordId,
  });

  final RecordType recordType;
  final String recordId;

  @override
  ConsumerState<AttachmentSection> createState() => _AttachmentSectionState();
}

class _AttachmentSectionState extends ConsumerState<AttachmentSection> {
  bool _uploading = false;

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: source, imageQuality: 100);
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    final error = await ref.read(attachmentActionsProvider).upload(
          recordType: widget.recordType,
          recordId: widget.recordId,
          sourcePath: picked.path,
          fileName: picked.name,
          mimeType: picked.mimeType ?? 'image/jpeg',
        );
    if (!mounted) return;
    setState(() => _uploading = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _remove(RecordAttachment attachment) async {
    final error =
        await ref.read(attachmentActionsProvider).remove(attachment);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final attachments = ref.watch(
        recordAttachmentsProvider((widget.recordType, widget.recordId)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Attachments', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        attachments.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Could not load attachments: $e',
              style: theme.textTheme.bodySmall),
          data: (items) => Column(
            children: [
              if (items.isEmpty)
                Text('No attachments yet.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: context.appColors.outline)),
              for (final item in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.image_outlined,
                      color: context.appColors.secondary),
                  title: Text(item.fileName,
                      style: theme.textTheme.bodyMedium,
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                      '${(item.sizeBytes / 1024).toStringAsFixed(0)} KB',
                      style: theme.textTheme.bodySmall),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline,
                        color: context.appColors.error, size: 20),
                    onPressed: () => _remove(item),
                  ),
                ),
            ],
          ),
        ),
        if (_uploading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          )
        else
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Camera'),
              ),
              TextButton.icon(
                onPressed: () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Gallery'),
              ),
            ],
          ),
      ],
    );
  }
}
