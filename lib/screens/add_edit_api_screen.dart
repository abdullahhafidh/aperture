import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/api_provider.dart';
import '../models/domain.dart';
import '../models/api.dart';

class AddEditApiScreen extends StatefulWidget {
  final Domain domain;
  final Api? api;

  const AddEditApiScreen({
    super.key,
    required this.domain,
    this.api,
  });

  @override
  State<AddEditApiScreen> createState() => _AddEditApiScreenState();
}

class _AddEditApiScreenState extends State<AddEditApiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _endpointController = TextEditingController();
  final _bodyController = TextEditingController();
  final _authKeyController = TextEditingController();

  String _selectedMethod = 'GET';
  String? _selectedAuthType;
  final List<MapEntry<String, String>> _headers = [];

  @override
  void initState() {
    super.initState();
    if (widget.api != null) {
      _nameController.text = widget.api!.apiName;
      _endpointController.text = widget.api!.apiEndpoint;
      _selectedMethod = widget.api!.method;
      _selectedAuthType = widget.api!.authType;
      _authKeyController.text = widget.api!.authKey ?? '';
      _bodyController.text = widget.api!.bodyTemplate ?? '';

      // Parse headers
      if (widget.api!.headers.isNotEmpty) {
        try {
          final headersMap = jsonDecode(widget.api!.headers) as Map<String, dynamic>;
          _headers.addAll(
            headersMap.entries.map((e) => MapEntry(e.key, e.value.toString())),
          );
        } catch (e) {
          // Invalid JSON, start with empty headers
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _endpointController.dispose();
    _bodyController.dispose();
    _authKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.api == null ? 'New API' : 'Edit API',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            _buildSectionTitle('Basic Information'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'API Name',
                hintText: 'e.g., Get User Profile',
                prefixIcon: const Icon(Icons.label_outline_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (value) => (value == null || value.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _selectedMethod,
                    decoration: InputDecoration(
                      labelText: 'Method',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']
                        .map((method) => DropdownMenuItem(value: method, child: Text(method)))
                        .toList(),
                    onChanged: (value) => setState(() => _selectedMethod = value!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: TextFormField(
                    controller: _endpointController,
                    decoration: InputDecoration(
                      labelText: 'Endpoint',
                      hintText: 'https://${widget.domain.domain}/api/...',
                      prefixIcon: const Icon(Icons.link_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Required';
                      if (!(Uri.tryParse(value)?.hasScheme ?? false)) return 'Invalid URL';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Headers'),
            const SizedBox(height: 8),
            _buildHeadersSection(),
            const SizedBox(height: 24),

            _buildSectionTitle('Authentication'),
            const SizedBox(height: 8),
            _buildAuthSection(),
            const SizedBox(height: 24),

            if (_selectedMethod != 'GET' && _selectedMethod != 'DELETE') ...[
              _buildSectionTitle('Request Body'),
              const SizedBox(height: 8),
              _buildBodySection(),
              const SizedBox(height: 32),
            ],

            ElevatedButton(
              onPressed: _saveApi,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text('Save API Configuration', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildHeadersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Headers',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addHeader,
                ),
              ],
            ),
            if (_headers.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  'No headers added',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._headers.asMap().entries.map((entry) {
                final index = entry.key;
                final header = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: header.key,
                          decoration: const InputDecoration(
                            labelText: 'Key',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            _headers[index] = MapEntry(value, header.value);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: header.value,
                          decoration: const InputDecoration(
                            labelText: 'Value',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            _headers[index] = MapEntry(header.key, value);
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _headers.removeAt(index);
                          });
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Authentication',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedAuthType,
              decoration: const InputDecoration(
                labelText: 'Auth Type',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('None')),
                const DropdownMenuItem(value: 'Bearer', child: Text('Bearer Token')),
                const DropdownMenuItem(value: 'Basic', child: Text('Basic Auth')),
                const DropdownMenuItem(value: 'ApiKey', child: Text('API Key')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedAuthType = value;
                });
              },
            ),
            if (_selectedAuthType != null) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _authKeyController,
                decoration: InputDecoration(
                  labelText: _selectedAuthType == 'Bearer'
                      ? 'Bearer Token'
                      : _selectedAuthType == 'Basic'
                          ? 'Basic Auth Token'
                          : 'API Key',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.key),
                ),
                obscureText: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBodySection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Request Body (JSON)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bodyController,
              decoration: const InputDecoration(
                labelText: 'Body',
                hintText: '{"key": "value"}',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 10,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  try {
                    jsonDecode(value);
                  } catch (e) {
                    return 'Invalid JSON format';
                  }
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  void _addHeader() {
    setState(() {
      _headers.add(const MapEntry('', ''));
    });
  }

  Future<void> _saveApi() async {
    if (_formKey.currentState!.validate()) {
      // Validate body JSON if present
      if (_bodyController.text.isNotEmpty) {
        try {
          jsonDecode(_bodyController.text);
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid JSON in body'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      final provider = context.read<ApiProvider>();

      // Convert headers to JSON
      final headersMap = <String, String>{};
      for (final header in _headers) {
        if (header.key.isNotEmpty && header.value.isNotEmpty) {
          headersMap[header.key] = header.value;
        }
      }

      final api = Api(
        id: widget.api?.id,
        apiName: _nameController.text.trim(),
        apiEndpoint: _endpointController.text.trim(),
        method: _selectedMethod,
        authType: _selectedAuthType,
        authKey: _authKeyController.text.isNotEmpty
            ? _authKeyController.text.trim()
            : null,
        headers: jsonEncode(headersMap),
        bodyTemplate: _bodyController.text.isNotEmpty
            ? _bodyController.text.trim()
            : null,
        createdAt: widget.api?.createdAt ?? DateTime.now(),
      );

      try {
        if (widget.api == null) {
          await provider.addApi(api);
          // Map API to domain
          final savedApis = await provider.loadApis();
          if (savedApis.isNotEmpty) {
            final savedApi = savedApis.lastWhere((a) => a.apiName == api.apiName);
            await provider.mapApiToDomain(widget.domain.id!, savedApi.id!);
          }
        } else {
          await provider.updateApi(api);
        }

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.api == null
                    ? 'API added successfully'
                    : 'API updated successfully',
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}

