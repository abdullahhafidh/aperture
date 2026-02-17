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
import 'package:http/http.dart' as http;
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Aperture',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        backgroundColor: colorScheme.surface,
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
      body: Column(
        children: [
          _buildDashboardHeader(context),
          const Expanded(child: DomainsScreen()),
        ],
      ),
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

  Widget _buildDashboardHeader(BuildContext context) {
    return Consumer2<DomainProvider, ApiProvider>(
      builder: (context, domainProvider, apiProvider, child) {
        final totalDomains = domainProvider.domains.length;
        // Calculate total APIs from the counts map in domainProvider
        final totalApis = domainProvider.apiCounts.values.fold(0, (sum, count) => sum + count);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
          ),
          child: Row(
            children: [
              _buildStatCard(
                context,
                'Domains',
                totalDomains.toString(),
                Icons.domain,
                Colors.blue,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                'Total APIs',
                totalApis.toString(),
                Icons.api,
                Colors.orange,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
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
      // Show dialog to get base URL and OpenAPI spec source
      final result = await showDialog<Map<String, String>>(
        context: context,
        builder: (context) => _OpenApiImportDialog(),
      );

      if (result == null) {
        return;
      }

      String? baseUrl = result['baseUrl']?.trim();
      if (baseUrl != null && baseUrl.isEmpty) {
        baseUrl = null;
      }
      final specUrl = result['specUrl'];
      final useUrl = result['useUrl'] == 'true';

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      Map<String, dynamic> spec;
      String content = '';
      String fileExtension = 'yaml';

      if (useUrl && specUrl != null && specUrl.isNotEmpty) {
        // Download from URL
        try {
          // Auto-fix common GitLab/GitHub URL patterns
          String fixedUrl = _fixSpecUrl(specUrl);
          final uri = Uri.parse(fixedUrl);
          
          // Add headers to help with CORS and content type
          final headers = {
            'Accept': 'application/json, application/yaml, text/yaml, text/plain, */*',
            'User-Agent': 'Aperture-API-Manager/1.0',
          };
          
          http.Response? response;
          bool usedProxy = false;
          
          // Try direct request first
          try {
            response = await http.get(uri, headers: headers).timeout(
              const Duration(seconds: 30),
              onTimeout: () {
                throw Exception('Request timeout after 30 seconds');
              },
            );
          } catch (e) {
            // Handle CORS and network errors - try CORS proxy as fallback
            String errorMessage = e.toString();
            bool isCorsError = errorMessage.contains('CORS') || 
                errorMessage.contains('XMLHttpRequest') ||
                errorMessage.contains('Failed to load') ||
                errorMessage.contains('Failed to fetch') ||
                errorMessage.contains('ClientException') ||
                errorMessage.contains('NetworkError') ||
                errorMessage.contains('Access-Control-Allow-Origin');
            
            // On web, any network error is likely a CORS issue, so try proxy
            if (kIsWeb && (isCorsError || errorMessage.contains('Exception'))) {
              // Try using CORS proxy as fallback
              try {
                final proxyUrl = _getCorsProxyUrl(fixedUrl);
                if (proxyUrl != null) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('CORS error detected. Trying CORS proxy...'),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                  
                  final proxyUri = Uri.parse(proxyUrl);
                  response = await http.get(proxyUri, headers: {
                    'Accept': 'application/json, application/yaml, text/yaml, text/plain, */*',
                  }).timeout(
                    const Duration(seconds: 30),
                    onTimeout: () {
                      throw Exception('Request timeout after 30 seconds');
                    },
                  );
                  
                  // Check if proxy returned an error
                  if (response.statusCode != 200) {
                    throw Exception('Proxy returned status ${response.statusCode}: ${response.body}');
                  }
                  
                  // Check if response body contains an error
                  if (response.body.trim().startsWith('{')) {
                    try {
                      final jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;
                      // Check for error in response
                      if (jsonResponse.containsKey('error')) {
                        throw Exception('Proxy error: ${jsonResponse['error']}');
                      }
                      // Some proxies wrap the response in JSON with 'contents' key
                      if (jsonResponse.containsKey('contents')) {
                        content = jsonResponse['contents'] as String;
                        usedProxy = true;
                      } else {
                        // If it's JSON but no 'contents', might be an error or different format
                        throw Exception('Unexpected proxy response format');
                      }
                    } catch (e) {
                      // If parsing fails and it's not the error we just threw, check if it's actually valid content
                      if (e.toString().contains('Proxy error') || e.toString().contains('Unexpected')) {
                        rethrow;
                      }
                      // Not JSON wrapped, use response body as-is
                      content = response.body;
                      usedProxy = true;
                    }
                  } else {
                    // Not JSON, use response body directly
                    content = response.body;
                    usedProxy = true;
                  }
                } else {
                  rethrow; // Re-throw original error if no proxy available
                }
              } catch (proxyError) {
                // First proxy failed, try alternative proxy
                try {
                  final altProxyUrl = _getAlternativeCorsProxyUrl(fixedUrl);
                  if (altProxyUrl != null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Trying alternative CORS proxy...'),
                          backgroundColor: Colors.orange,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                    
                    final altProxyUri = Uri.parse(altProxyUrl);
                    response = await http.get(altProxyUri, headers: {
                      'Accept': 'application/json, application/yaml, text/yaml, text/plain, */*',
                    }).timeout(
                      const Duration(seconds: 30),
                      onTimeout: () {
                        throw Exception('Request timeout after 30 seconds');
                      },
                    );
                    
                    // Check if proxy returned an error
                    if (response.statusCode != 200) {
                      throw Exception('Alternative proxy returned status ${response.statusCode}: ${response.body}');
                    }
                    
                    // Check if response body contains an error
                    if (response.body.trim().startsWith('{')) {
                      try {
                        final jsonResponse = jsonDecode(response.body) as Map<String, dynamic>;
                        // Check for error in response
                        if (jsonResponse.containsKey('error')) {
                          throw Exception('Alternative proxy error: ${jsonResponse['error']}');
                        }
                        // Some proxies wrap the response in JSON with 'contents' key
                        if (jsonResponse.containsKey('contents')) {
                          content = jsonResponse['contents'] as String;
                          usedProxy = true;
                        } else {
                          // If it's JSON but no 'contents', might be an error or different format
                          throw Exception('Unexpected alternative proxy response format');
                        }
                      } catch (e) {
                        // If parsing fails and it's not the error we just threw, check if it's actually valid content
                        if (e.toString().contains('proxy error') || e.toString().contains('Unexpected')) {
                          rethrow;
                        }
                        // Not JSON wrapped, use response body as-is
                        content = response.body;
                        usedProxy = true;
                      }
                    } else {
                      // Not JSON, use response body directly
                      content = response.body;
                      usedProxy = true;
                    }
                  } else {
                    throw proxyError; // Re-throw if no alternative proxy
                  }
                } catch (altProxyError) {
                  // Second proxy failed, try third proxy
                  try {
                    final thirdProxyUrl = _getThirdCorsProxyUrl(fixedUrl);
                    if (thirdProxyUrl != null) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Trying third CORS proxy...'),
                            backgroundColor: Colors.orange,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                      
                      final thirdProxyUri = Uri.parse(thirdProxyUrl);
                      response = await http.get(thirdProxyUri, headers: {
                        'Accept': 'application/json, application/yaml, text/yaml, text/plain, */*',
                        'X-Requested-With': 'XMLHttpRequest',
                      }).timeout(
                        const Duration(seconds: 30),
                        onTimeout: () {
                          throw Exception('Request timeout after 30 seconds');
                        },
                      );
                      
                      // Check if proxy returned an error
                      if (response.statusCode != 200) {
                        throw Exception('Third proxy returned status ${response.statusCode}: ${response.body}');
                      }
                      
                      // Third proxy typically returns content directly
                      content = response.body;
                      usedProxy = true;
                    } else {
                      throw altProxyError; // Re-throw if no third proxy
                    }
                  } catch (thirdProxyError) {
                    // All proxies failed, show helpful error with download link
                    if (context.mounted) {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Download Failed'),
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Unable to download the OpenAPI spec due to CORS restrictions.\n\n'
                                  'All CORS proxy services failed. This is a browser security limitation.\n\n'
                                  'Please use the "Upload file" option instead:',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  '1. Click "OK" to close this dialog',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '2. Select "Upload file" option',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '3. Download the file manually from:',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                SelectableText(
                                  fixedUrl,
                                  style: const TextStyle(fontSize: 11, color: Colors.blue),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '4. Upload the downloaded file',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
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
                    return;
                  }
                }
              }
            } else {
              // Not a CORS error, show original error with suggestion to use upload
              if (context.mounted) {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Download Failed'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          'Error: $errorMessage\n\n'
                          'Please try using the "Upload file" option instead.',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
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
              return;
            }
          }
          
          // Ensure response was assigned
          if (response == null) {
            if (context.mounted) {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Download Failed'),
                  content: const SelectableText(
                    'Failed to download OpenAPI spec: No response received',
                    style: TextStyle(fontSize: 14),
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
            return;
          }
          
          // At this point, response is guaranteed to be non-null
          final httpResponse = response;
          
          if (httpResponse.statusCode != 200) {
            if (context.mounted) {
              Navigator.pop(context);
              String errorMessage = 'Failed to download OpenAPI spec. Status code: ${httpResponse.statusCode}';
              
              if (httpResponse.statusCode == 403) {
                // Show dialog with instructions for 403
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('403 Forbidden'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'The server is blocking the request (likely due to CORS restrictions).\n\n'
                          'Please use the "Upload file" option instead:',
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '1. Click "Cancel" to close this dialog',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '2. Select "Upload file" option',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '3. Download the file manually from:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          fixedUrl,
                          style: const TextStyle(fontSize: 11, color: Colors.blue),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '4. Upload the downloaded file',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
                return;
              } else if (httpResponse.statusCode == 404) {
                errorMessage = '404 Not Found: The OpenAPI spec file was not found at this URL.\n\n'
                    'Please verify the URL is correct.';
              }
              
              // Show dialog with selectable error message
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Download Failed'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          errorMessage,
                          style: const TextStyle(fontSize: 14),
                        ),
                        if (httpResponse.statusCode != 403 && httpResponse.statusCode != 404) ...[
                          const SizedBox(height: 16),
                          SelectableText(
                            'Response body: ${httpResponse.body.length > 500 ? "${httpResponse.body.substring(0, 500)}..." : httpResponse.body}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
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
            return;
          }

          // Only set content if it wasn't already set from proxy JSON response
          if (content.isEmpty) {
            content = httpResponse.body;
          }
          
          // Check if we got HTML instead of the actual file (common with /blob/ URLs)
          // Skip this check if we used a proxy (proxy might wrap the content)
          if (!usedProxy && (content.trim().startsWith('<!DOCTYPE') || 
              content.trim().startsWith('<!doctype') ||
              content.trim().startsWith('<html') ||
              content.trim().startsWith('<HTML'))) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Received HTML instead of OpenAPI spec. Please use the raw file URL (e.g., /raw/ instead of /blob/ for GitLab).'),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 5),
                ),
              );
            }
            return;
          }
          
          // Detect file extension from URL
          final path = uri.path.toLowerCase();
          if (path.endsWith('.json')) {
            fileExtension = 'json';
          } else if (path.endsWith('.yaml') || path.endsWith('.yml')) {
            fileExtension = path.endsWith('.yaml') ? 'yaml' : 'yml';
          } else {
            // Try to detect from content
            if (content.trim().startsWith('openapi:') || 
                content.trim().startsWith('swagger:') ||
                content.trim().startsWith('---')) {
              fileExtension = 'yaml';
            } else if (content.trim().startsWith('{') || content.trim().startsWith('[')) {
              fileExtension = 'json';
            }
          }
        } catch (e) {
          if (context.mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error downloading OpenAPI spec: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      } else {
        // Pick OpenAPI spec file
        // On Android, FileType.any works better than FileType.custom for YAML files
        // Note: allowedExtensions cannot be used with FileType.any, so we validate manually
        FilePickerResult? fileResult = await FilePicker.platform.pickFiles(
          type: FileType.any,
        );

        if (fileResult == null) {
          if (context.mounted) {
            Navigator.pop(context);
          }
          return;
        }
        
        if (kIsWeb) {
          // For web, get bytes from platform file
          final bytes = fileResult.files.single.bytes ?? [];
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
          content = utf8.decode(bytes.cast<int>());
          fileExtension = fileResult.files.single.extension ?? 'json';
        } else {
          // For mobile/desktop
          if (fileResult.files.single.path == null) {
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
          // Try extension property first
          if (fileResult.files.single.extension != null && fileResult.files.single.extension!.isNotEmpty) {
            fileExtension = fileResult.files.single.extension!.toLowerCase();
          }
          
          // Try name property
          if (fileExtension.isEmpty) {
            final name = fileResult.files.single.name;
            if (name.contains('.')) {
              fileExtension = name.split('.').last.toLowerCase();
            }
          }
          
          // Try extracting from path (handle both / and \ separators)
          if (fileExtension.isEmpty && fileResult.files.single.path != null) {
            final path = fileResult.files.single.path!;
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
          final file = File(fileResult.files.single.path!);
          content = await file.readAsString();
          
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

      // Extract base URL from spec if not provided
      String finalBaseUrl = baseUrl ?? '';
      if (finalBaseUrl.isEmpty) {
        // Try to get from spec servers
        final servers = spec['servers'] as List<dynamic>?;
        if (servers != null && servers.isNotEmpty) {
          final server = servers[0] as Map<String, dynamic>;
          final serverUrl = server['url'] as String? ?? '';
          if (serverUrl.isNotEmpty) {
            final uri = Uri.tryParse(serverUrl);
            if (uri != null && uri.hasScheme && uri.hasAuthority) {
              finalBaseUrl = '${uri.scheme}://${uri.authority}';
            } else {
              finalBaseUrl = serverUrl;
            }
            // Remove trailing slash
            if (finalBaseUrl.endsWith('/')) {
              finalBaseUrl = finalBaseUrl.substring(0, finalBaseUrl.length - 1);
            }
          }
        }
        
        // If still empty, try to extract from spec URL
        if (finalBaseUrl.isEmpty && useUrl && specUrl != null && specUrl.isNotEmpty) {
          try {
            final uri = Uri.parse(specUrl);
            if (uri.hasScheme && uri.hasAuthority) {
              finalBaseUrl = '${uri.scheme}://${uri.authority}';
            }
          } catch (e) {
            // Ignore
          }
        }
        
        // If still empty, use a default
        if (finalBaseUrl.isEmpty) {
          finalBaseUrl = 'https://api.example.com';
        }
      }

      final importService = OpenApiImportService();
      final importResult = await importService.importFromOpenApiSpec(spec, finalBaseUrl);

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
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error importing OpenAPI spec: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _fixSpecUrl(String url) {
    // Auto-fix GitLab /blob/ URLs to /raw/ URLs
    if (url.contains('/blob/')) {
      url = url.replaceAll('/blob/', '/raw/');
    }
    // Auto-fix GitHub /blob/ URLs to /raw/ URLs
    if (url.contains('github.com') && url.contains('/blob/')) {
      url = url.replaceAll('/blob/', '/raw/');
    }
    
    // For GitLab, ensure we're using the raw endpoint
    if (url.contains('gitlab.com') && !url.contains('/raw/') && !url.contains('/-/raw/')) {
      // Try to convert GitLab URLs to raw format
      if (url.contains('/-/blob/')) {
        url = url.replaceAll('/-/blob/', '/-/raw/');
      }
    }
    
    return url;
  }
  
  String? _getCorsProxyUrl(String url) {
    // Use a public CORS proxy as fallback (for development/testing)
    // Note: In production, you might want to use your own proxy server
    if (kIsWeb) {
      // Try using a CORS proxy service
      // Using corsproxy.io as it's more reliable for GitLab URLs
      return 'https://corsproxy.io/?${Uri.encodeComponent(url)}';
    }
    return null;
  }
  
  String? _getAlternativeCorsProxyUrl(String url) {
    // Alternative proxy service if the first one fails
    if (kIsWeb) {
      // Try using allorigins.win with /get endpoint as alternative
      return 'https://api.allorigins.win/get?url=${Uri.encodeComponent(url)}';
    }
    return null;
  }
  
  String? _getThirdCorsProxyUrl(String url) {
    // Third proxy service as last resort
    if (kIsWeb) {
      // Try using cors-anywhere or another service
      // Note: cors-anywhere requires a demo server or self-hosted instance
      // Using a public instance (may be rate-limited)
      return 'https://cors-anywhere.herokuapp.com/${Uri.encodeComponent(url)}';
    }
    return null;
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
  final _baseUrlController = TextEditingController();
  final _specUrlController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _useUrl = false;

  @override
  void dispose() {
    _baseUrlController.dispose();
    _specUrlController.dispose();
    super.dispose();
  }

  void _onSpecUrlChanged(String value) {
    // Auto-extract base URL from spec URL if base URL is empty
    if (_baseUrlController.text.isEmpty && value.isNotEmpty) {
      try {
        final uri = Uri.parse(value);
        if (uri.hasScheme && uri.hasAuthority) {
          // Extract base URL from spec URL (e.g., https://gitlab.com from spec URL)
          final baseUrl = '${uri.scheme}://${uri.authority}';
          _baseUrlController.text = baseUrl;
        }
      } catch (e) {
        // Ignore parsing errors
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import OpenAPI Spec'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Source selection
              const Text(
                'Source:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _useUrl = false;
                        });
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<bool>(
                            value: false,
                            groupValue: _useUrl,
                            onChanged: (value) {
                              setState(() {
                                _useUrl = false;
                              });
                            },
                          ),
                          const Text('Upload file'),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _useUrl = true;
                        });
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<bool>(
                            value: true,
                            groupValue: _useUrl,
                            onChanged: (value) {
                              setState(() {
                                _useUrl = true;
                              });
                            },
                          ),
                          const Text('From URL'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Spec URL or file picker
              if (_useUrl) ...[
                TextFormField(
                  controller: _specUrlController,
                  decoration: const InputDecoration(
                    labelText: 'OpenAPI Spec URL',
                    hintText: 'https://gitlab.com/.../openapi.yaml',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.cloud_download),
                    helperText: 'URL to the OpenAPI spec file (JSON or YAML)',
                  ),
                  onChanged: _onSpecUrlChanged,
                  validator: (value) {
                    if (_useUrl && (value == null || value.isEmpty)) {
                      return 'Please enter an OpenAPI spec URL';
                    }
                    if (_useUrl && value != null && value.isNotEmpty) {
                      final uri = Uri.tryParse(value);
                      if (uri == null || !uri.hasScheme) {
                        return 'Please enter a valid URL';
                      }
                    }
                    return null;
                  },
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, size: 20, color: Colors.grey),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You will select the OpenAPI spec file after clicking Continue',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 16),
              
              // Base URL field
              const Text(
                'API Base URL:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _baseUrlController,
                decoration: const InputDecoration(
                  labelText: 'Base URL (optional)',
                  hintText: 'https://api.example.com',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.link),
                  helperText: 'Will be extracted from spec if not provided',
                ),
                validator: (value) {
                  // Base URL is optional - can be extracted from spec
                  if (value != null && value.isNotEmpty) {
                    final uri = Uri.tryParse(value);
                    if (uri == null || !uri.hasScheme) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
              ),
            ],
          ),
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
              Navigator.pop(context, {
                'baseUrl': _baseUrlController.text.trim(),
                'specUrl': _specUrlController.text.trim(),
                'useUrl': _useUrl.toString(),
              });
            }
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

