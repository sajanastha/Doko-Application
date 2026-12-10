import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/custom_button.dart';
import 'report_localizations.dart';

const int _maxEvidenceCount = 5;
const int _maxEvidenceBytes = 10 * 1024 * 1024;
const Set<String> _allowedEvidenceExtensions = {'jpg', 'jpeg', 'png', 'webp'};

class _EvidencePhoto {
  final String name;
  final Uint8List bytes;

  const _EvidencePhoto(this.name, this.bytes);
}

class ReportUserScreen extends StatefulWidget {
  final int reportedUserId;
  final String reportedUserName;

  const ReportUserScreen({
    super.key,
    required this.reportedUserId,
    required this.reportedUserName,
  });

  @override
  State<ReportUserScreen> createState() => _ReportUserScreenState();
}

class _ReportUserScreenState extends State<ReportUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final List<_EvidencePhoto> _photos = [];
  String _category = 'scam_fraud';
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _evidenceError;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final strings = ReportLocalizations.of(context);
    final remaining = _maxEvidenceCount - _photos.length;
    if (remaining <= 0) return;
    try {
      final picked = await _picker.pickMultiImage(limit: remaining);
      final accepted = <_EvidencePhoto>[];
      String? error;
      for (final file in picked) {
        final extension = file.name.split('.').last.toLowerCase();
        if (!_allowedEvidenceExtensions.contains(extension)) {
          error = strings.t('invalidPhotoType');
          continue;
        }
        final size = await file.length();
        if (size > _maxEvidenceBytes) {
          error = strings.t('photoTooLarge');
          continue;
        }
        accepted.add(_EvidencePhoto(file.name, await file.readAsBytes()));
      }
      if (!mounted) return;
      setState(() {
        _photos.addAll(accepted.take(remaining));
        if (_photos.isNotEmpty) _evidenceError = null;
      });
      if (error != null) _showMessage(error);
    } catch (_) {
      if (mounted) _showMessage(strings.t('photoPickerError'));
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final formIsValid = _formKey.currentState!.validate();
    if (_photos.isEmpty) {
      setState(
        () =>
            _evidenceError = ReportLocalizations.of(context)
                .t('evidenceRequired'),
      );
    }
    if (!formIsValid || _photos.isEmpty) return;
    setState(() => _isSubmitting = true);
    try {
      await ApiService.instance.createReport(
        reportedUserId: widget.reportedUserId,
        category: _category,
        description: _descriptionController.text.trim(),
        evidence: _photos
            .map((photo) => (filename: photo.name, bytes: photo.bytes))
            .toList(),
      );
      if (mounted) setState(() => _submitted = true);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage(ReportLocalizations.of(context).t('submitError'));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ReportLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(strings.t('reportUser'))),
      body: _submitted ? _buildSuccess() : _buildForm(),
    );
  }

  Widget _buildForm() {
    final strings = ReportLocalizations.of(context);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            strings.reporting(widget.reportedUserName),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(strings.t('privacy')),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(labelText: strings.t('reason')),
            items:
                [
                  ('scam_fraud', 'scam'),
                  ('fake_profile', 'fake'),
                  ('payment_issues', 'payment'),
                  ('harassment', 'harassment'),
                  ('other', 'other'),
                ].map((option) {
                  return DropdownMenuItem(
                    value: option.$1,
                    child: Text(strings.t(option.$2)),
                  );
                }).toList(),
            onChanged: (value) {
              if (value != null) setState(() => _category = value);
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            minLines: 4,
            maxLines: 7,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: strings.t('explanation'),
              hintText: strings.t('explanationHint'),
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
            validator: (value) {
              final length = value?.trim().length ?? 0;
              return length < 10 || length > 2000
                  ? strings.t('explanationValidation')
                  : null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${strings.t('evidence')} (${_photos.length}/$_maxEvidenceCount)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _photos.length < _maxEvidenceCount
                    ? _addPhotos
                    : null,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(strings.t('addPhoto')),
              ),
            ],
          ),
          Text(strings.t('evidenceHint')),
          if (_evidenceError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _evidenceError!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.error),
              ),
            ),
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (var i = 0; i < _photos.length; i++) _preview(i)],
            ),
          ],
          const SizedBox(height: 24),
          CustomButton(
            label: strings.t('submit'),
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _preview(int index) {
    final photo = _photos[index];
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            photo.bytes,
            width: 88,
            height: 88,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: IconButton.filledTonal(
            visualDensity: VisualDensity.compact,
            tooltip: ReportLocalizations.of(context).t('removePhoto'),
            onPressed: () => setState(() {
              _photos.removeAt(index);
              _evidenceError = _photos.isEmpty
                  ? ReportLocalizations.of(context).t('evidenceRequired')
                  : null;
            }),
            icon: const Icon(Icons.close, size: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccess() {
    final strings = ReportLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 64),
            const SizedBox(height: 18),
            Text(strings.t('submitted'), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(
              strings.t('submittedDescription'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
