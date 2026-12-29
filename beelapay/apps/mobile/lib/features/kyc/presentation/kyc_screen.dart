import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../auth/application/auth_providers.dart';

const _docTypes = {
  'national_id': 'National ID',
  'passport': 'Passport',
  'drivers_license': "Driver's license",
  'proof_of_address': 'Proof of address',
  'selfie': 'Selfie',
};

/// Identity verification (KYC) — document upload, submission and status
/// (brief item 14; M02). Mirrors apps/web/src/features/kyc/KycPage.jsx.
class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  String _docType = 'national_id';
  List<dynamic> _documents = [];
  final Set<String> _selectedIds = {};
  Map<String, dynamic>? _status;
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(authApiProvider);
      final documents = await api.listKycDocuments();
      final status = await api.kycStatus();
      if (mounted) setState(() {
        _documents = documents;
        _status = status;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    try {
      await ref.read(authApiProvider).uploadKycDocument(
            docType: _docType,
            filePath: picked.path,
            filename: picked.name,
          );
      setState(() => _message = 'Document uploaded.');
      await _load();
    } catch (_) {
      setState(() => _message = 'Upload failed.');
    }
  }

  Future<void> _submit() async {
    if (_selectedIds.isEmpty) return;
    try {
      final status = await ref.read(authApiProvider).submitKyc(_selectedIds.toList());
      setState(() {
        _status = status;
        _selectedIds.clear();
        _message = null;
      });
    } catch (_) {
      setState(() => _message = 'Submission failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Identity verification')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current status', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          (_status?['status'] as String? ?? 'not_submitted').replaceAll('_', ' '),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (_status?['reviewerNotes'] != null) ...[
                          const SizedBox(height: 4),
                          Text(_status!['reviewerNotes'], style: const TextStyle(fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Upload a document', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        DropdownButton<String>(
                          value: _docType,
                          isExpanded: true,
                          items: _docTypes.entries
                              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                              .toList(),
                          onChanged: (value) => setState(() => _docType = value ?? _docType),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: _pickAndUpload,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Choose & upload'),
                        ),
                        if (_message != null) Text(_message!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your documents', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        const Text(
                          'Select the documents to include in your submission.',
                          style: TextStyle(fontSize: 12),
                        ),
                        if (_documents.isEmpty) const Text('No documents uploaded yet.'),
                        ..._documents.map(
                          (doc) => CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _selectedIds.contains(doc['id']),
                            title: Text(_docTypes[doc['docType']] ?? doc['docType']),
                            subtitle: Text(doc['originalFilename'] ?? ''),
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedIds.add(doc['id']);
                                } else {
                                  _selectedIds.remove(doc['id']);
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _selectedIds.isEmpty ? null : _submit,
                          child: const Text('Submit for review'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
