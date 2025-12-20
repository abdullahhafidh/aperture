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
        title: Text(widget.api == null ? 'Add API' : 'Edit API'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // API Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'API Name',
                hintText: 'e.g., Get Users',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter an API name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // HTTP Method
            DropdownButtonFormField<String>(
              value: _selectedMethod,
              decoration: const InputDecoration(
                labelText: 'HTTP Method',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.http),
              ),
              items: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']
                  .map((method) => DropdownMenuItem(
                        value: method,
                        child: Text(method),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // API Endpoint
            TextFormField(
              controller: _endpointController,
              decoration: InputDecoration(
                labelText: 'API Endpoint',
                hintText: 'https://${widget.domain.domain}/api/users',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.link),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter an API endpoint';
                }
                final uri = Uri.tryParse(value);
                if (uri == null || !uri.hasScheme) {
                  return 'Please enter a valid URL';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Headers Section
            _buildHeadersSection(),
            const SizedBox(height: 16),

            // Authentication Section
            _buildAuthSection(),
            const SizedBox(height: 16),

            // Body Section (for POST, PUT, PATCH)
            if (_selectedMethod != 'GET' && _selectedMethod != 'DELETE')
              _buildBodySection(),

            const SizedBox(height: 24),

            // Save Button
            ElevatedButton(
              onPressed: _saveApi,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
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

