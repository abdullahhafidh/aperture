import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../providers/domain_provider.dart';
import '../providers/api_provider.dart';
import 'domains_screen.dart';
import 'add_edit_domain_screen.dart';
import '../services/export_service.dart';
import '../services/import_service.dart';
import '../services/openapi_import_service.dart';
import 'api_call_history_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:yaml/yaml.dart';
import 'dart:io';
import 'dart:convert';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DomainProvider>().loadDomains();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aperture - API Manager'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.upload_file, size: 20),
                    SizedBox(width: 8),
                    Text('Export to Excel'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.download, size: 20),
                    SizedBox(width: 8),
                    Text('Import from Excel'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'import_openapi',
                child: Row(
                  children: [
                    Icon(Icons.api, size: 20),
                    SizedBox(width: 8),
                    Text('Import from OpenAPI Spec'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'history',
                child: Row(
                  children: [
                    Icon(Icons.history, size: 20),
                    SizedBox(width: 8),
                    Text('View All History'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'export') {
                _exportToExcel(context);
              } else if (value == 'import') {
                _importFromExcel(context);
              } else if (value == 'import_openapi') {
                _importFromOpenApi(context);
              } else if (value == 'history') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ApiCallHistoryScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: const DomainsScreen(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEditDomainScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _exportToExcel(BuildContext context) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final exportService = ExportService();
      final filePath = await exportService.exportToExcel();

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        if (filePath != null) {
          if (filePath == 'web_export') {
            // For web, show success message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Export completed! Check your downloads folder.'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            // For mobile/desktop, open the file
            await exportService.openFile(filePath);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Export completed! File saved to: $filePath'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Export failed. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _importFromExcel(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        List<int> bytes;
        if (kIsWeb) {
          // For web, get bytes from platform file
          bytes = result.files.single.bytes ?? [];
          if (bytes.isEmpty) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error reading file. Please try again.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        } else {
          // For mobile/desktop
          if (result.files.single.path == null) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error reading file path.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
          final file = File(result.files.single.path!);
          bytes = await file.readAsBytes();
        }

        final importService = ImportService();
        final importResult = await importService.importFromExcel(bytes);

        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog

          // Reload data
          context.read<DomainProvider>().loadDomains();
          context.read<ApiProvider>().loadApis();

          // Show result
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Import Result'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Domains imported: ${importResult.domainsImported}'),
                    Text('APIs imported: ${importResult.apisImported}'),
                    Text('Mappings imported: ${importResult.mappingsImported}'),
                    if (importResult.hasErrors) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Errors:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ...importResult.errors.map((error) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '• $error',
                              style: const TextStyle(color: Colors.red, fontSize: 12),
                            ),
                          )),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error importing: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _importFromOpenApi(BuildContext context) async {
    try {
      // Show dialog to get base URL
      final baseUrl = await showDialog<String>(
        context: context,
        builder: (context) => _OpenApiImportDialog(),
      );

      if (baseUrl == null || baseUrl.isEmpty) {
        return;
      }

      // Pick OpenAPI spec file
      // On Android, FileType.any works better than FileType.custom for YAML files
      // Note: allowedExtensions cannot be used with FileType.any, so we validate manually
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        Map<String, dynamic> spec;
        
        if (kIsWeb) {
          // For web, get bytes from platform file
          final bytes = result.files.single.bytes ?? [];
          if (bytes.isEmpty) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error reading file. Please try again.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
          final content = utf8.decode(bytes.cast<int>());
          spec = _parseOpenApiContent(content, result.files.single.extension ?? 'json');
        } else {
          // For mobile/desktop
          if (result.files.single.path == null) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error reading file path.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
          
          // Get file extension from multiple sources
          String fileExtension = '';
          
          // Try extension property first
          if (result.files.single.extension != null && result.files.single.extension!.isNotEmpty) {
            fileExtension = result.files.single.extension!.toLowerCase();
          }
          
          // Try name property
          if (fileExtension.isEmpty && result.files.single.name != null) {
            final name = result.files.single.name!;
            if (name.contains('.')) {
              fileExtension = name.split('.').last.toLowerCase();
            }
          }
          
          // Try extracting from path (handle both / and \ separators)
          if (fileExtension.isEmpty && result.files.single.path != null) {
            final path = result.files.single.path!;
            // Handle both forward and backward slashes (Android uses /, Windows uses \)
            String fileName = path;
            if (path.contains('/')) {
              fileName = path.split('/').last;
            } else if (path.contains('\\')) {
              fileName = path.split('\\').last;
            } else {
              fileName = path.split(Platform.pathSeparator).last;
            }
            if (fileName.contains('.')) {
              fileExtension = fileName.split('.').last.toLowerCase();
            }
          }
          
          // Read file content
          final file = File(result.files.single.path!);
          final content = await file.readAsString();
          
          // If still no extension, try to detect from file content
          if (fileExtension.isEmpty) {
            // Try to detect YAML (starts with common YAML patterns)
            if (content.trim().startsWith('openapi:') || 
                content.trim().startsWith('swagger:') ||
                content.trim().startsWith('---')) {
              fileExtension = 'yaml';
            } 
            // Try to detect JSON (starts with { or [)
            else if (content.trim().startsWith('{') || content.trim().startsWith('[')) {
              fileExtension = 'json';
            }
          }
          
          // Validate file extension
          if (!['json', 'yaml', 'yml'].contains(fileExtension)) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Invalid file type. Detected extension: ${fileExtension.isEmpty ? "none" : fileExtension}. Please select a JSON or YAML file (.json, .yaml, or .yml).'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 5),
                ),
              );
            }
            return;
          }
          
          spec = _parseOpenApiContent(content, fileExtension);
        }

        final importService = OpenApiImportService();
        final importResult = await importService.importFromOpenApiSpec(spec, baseUrl);

        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog

          // Reload data
          context.read<DomainProvider>().loadDomains();
          context.read<ApiProvider>().loadApis();

          // Show result
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('OpenAPI Import Result'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('APIs imported: ${importResult.apisImported}'),
                    if (importResult.hasErrors) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Errors:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ...importResult.errors.map((error) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '• $error',
                              style: const TextStyle(color: Colors.red, fontSize: 12),
                            ),
                          )),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error importing OpenAPI spec: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _parseOpenApiContent(String content, String extension) {
    if (extension == 'yaml' || extension == 'yml') {
      // Parse YAML
      final yamlDoc = loadYaml(content);
      final result = _yamlToJson(yamlDoc);
      return result as Map<String, dynamic>;
    } else {
      // Parse JSON
      return jsonDecode(content) as Map<String, dynamic>;
    }
  }

  dynamic _yamlToJson(dynamic yaml) {
    if (yaml is Map) {
      return Map<String, dynamic>.from(
        yaml.map((key, value) => MapEntry(key.toString(), _yamlToJson(value))),
      );
    } else if (yaml is List) {
      return yaml.map((e) => _yamlToJson(e)).toList();
    } else {
      return yaml;
    }
  }
}

class _OpenApiImportDialog extends StatefulWidget {
  @override
  State<_OpenApiImportDialog> createState() => _OpenApiImportDialogState();
}

class _OpenApiImportDialogState extends State<_OpenApiImportDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import OpenAPI Spec'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.example.com',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a base URL';
                }
                final uri = Uri.tryParse(value);
                if (uri == null || !uri.hasScheme) {
                  return 'Please enter a valid URL';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            const Text(
              'Select an OpenAPI spec file (JSON or YAML)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

