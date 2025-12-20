import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../providers/api_provider.dart';
import '../models/domain.dart';
import '../models/api.dart';
import 'add_edit_api_screen.dart';
import 'execute_api_screen.dart';

class ApisScreen extends StatefulWidget {
  final Domain domain;

  const ApisScreen({super.key, required this.domain});

  @override
  State<ApisScreen> createState() => _ApisScreenState();
}

class _ApisScreenState extends State<ApisScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _expandedPaths = {};
  final Set<String> _selectedMethods = {};
  final Set<String> _selectedAuthTypes = {};
  String _searchQuery = '';
  // Cache for sorted API lists to avoid re-sorting on every build
  final Map<String, List<Api>> _sortedApisCache = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ApiProvider>().loadApisByDomain(widget.domain.id!);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _extractPath(String endpoint) {
    try {
      final uri = Uri.parse(endpoint);
      return uri.path;
    } catch (e) {
      // If parsing fails, try to extract path manually
      final parts = endpoint.split('/');
      if (parts.length > 1) {
        return '/${parts.sublist(1).join('/')}';
      }
      return endpoint;
    }
  }

  String _getBasePath(String path) {
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return '/';
    // Get the first segment as base path
    return '/${segments[0]}';
  }

  Map<String, List<Api>> _groupApisByPath(List<Api> apis) {
    final Map<String, List<Api>> grouped = {};
    for (final api in apis) {
      final path = _extractPath(api.apiEndpoint);
      final basePath = _getBasePath(path);
      if (!grouped.containsKey(basePath)) {
        grouped[basePath] = [];
      }
      grouped[basePath]!.add(api);
    }
    return grouped;
  }

  List<Api> _filterApis(List<Api> apis) {
    return apis.where((api) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final matchesSearch = api.apiName.toLowerCase().contains(_searchQuery) ||
            api.apiEndpoint.toLowerCase().contains(_searchQuery) ||
            api.method.toLowerCase().contains(_searchQuery);
        if (!matchesSearch) return false;
      }

      // Method filter
      if (_selectedMethods.isNotEmpty) {
        if (!_selectedMethods.contains(api.method.toUpperCase())) {
          return false;
        }
      }

      // Auth type filter
      if (_selectedAuthTypes.isNotEmpty) {
        if (api.authType == null || !_selectedAuthTypes.contains(api.authType)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.domain.domain),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search APIs by name, endpoint, or method...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                ),
              ),
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    _buildFilterChip(
                      'GET',
                      Colors.green,
                      _selectedMethods.contains('GET'),
                      (selected) {
                        _sortedApisCache.clear(); // Clear cache when filters change
                        // Update immediately - the filtering is already optimized
                        setState(() {
                          if (selected) {
                            _selectedMethods.add('GET');
                          } else {
                            _selectedMethods.remove('GET');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'POST',
                      Colors.blue,
                      _selectedMethods.contains('POST'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedMethods.add('POST');
                          } else {
                            _selectedMethods.remove('POST');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'PUT',
                      Colors.orange,
                      _selectedMethods.contains('PUT'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedMethods.add('PUT');
                          } else {
                            _selectedMethods.remove('PUT');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'PATCH',
                      Colors.purple,
                      _selectedMethods.contains('PATCH'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedMethods.add('PATCH');
                          } else {
                            _selectedMethods.remove('PATCH');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'DELETE',
                      Colors.red,
                      _selectedMethods.contains('DELETE'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedMethods.add('DELETE');
                          } else {
                            _selectedMethods.remove('DELETE');
                          }
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      'Bearer Token',
                      Colors.teal,
                      _selectedAuthTypes.contains('Bearer Token'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedAuthTypes.add('Bearer Token');
                          } else {
                            _selectedAuthTypes.remove('Bearer Token');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'API Key',
                      Colors.indigo,
                      _selectedAuthTypes.contains('API Key'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedAuthTypes.add('API Key');
                          } else {
                            _selectedAuthTypes.remove('API Key');
                          }
                        });
                      },
                    ),
                    _buildFilterChip(
                      'Basic Auth',
                      Colors.brown,
                      _selectedAuthTypes.contains('Basic Auth'),
                      (selected) {
                        setState(() {
                          _sortedApisCache.clear(); // Clear cache when filters change
                          if (selected) {
                            _selectedAuthTypes.add('Basic Auth');
                          } else {
                            _selectedAuthTypes.remove('Basic Auth');
                          }
                        });
                      },
                    ),
                    if (_selectedMethods.isNotEmpty || _selectedAuthTypes.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ActionChip(
                          label: const Text('Clear Filters'),
                          onPressed: () {
                            setState(() {
                              _sortedApisCache.clear(); // Clear cache when filters change
                              _selectedMethods.clear();
                              _selectedAuthTypes.clear();
                            });
                          },
                          avatar: const Icon(Icons.clear, size: 18),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Consumer<ApiProvider>(
        builder: (context, apiProvider, child) {
          if (apiProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allApis = apiProvider.apis;
          final filteredApis = _filterApis(allApis);

          if (allApis.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.api_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No APIs configured',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the + button to add an API',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            );
          }

          if (filteredApis.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No APIs match your filters',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _selectedMethods.clear();
                        _selectedAuthTypes.clear();
                      });
                    },
                    child: const Text('Clear all filters'),
                  ),
                ],
              ),
            );
          }

          final groupedApis = _groupApisByPath(filteredApis);
          final sortedPaths = groupedApis.keys.toList()..sort();

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: sortedPaths.length,
            itemBuilder: (context, index) {
              final path = sortedPaths[index];
              final pathApis = groupedApis[path]!;
              final isExpanded = _expandedPaths.contains(path);
              
              // Sort once per path group (not per item)
              // For large lists, we'll use ListView.builder which handles rendering efficiently
              final sortedPathApis = List<Api>.from(pathApis)..sort((a, b) => a.apiEndpoint.compareTo(b.apiEndpoint));

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ExpansionTile(
                  key: ValueKey(path),
                  initiallyExpanded: isExpanded,
                  onExpansionChanged: (expanded) {
                    // Update state immediately - setState is safe here
                    if (mounted) {
                      setState(() {
                        if (expanded) {
                          _expandedPaths.add(path);
                        } else {
                          _expandedPaths.remove(path);
                        }
                      });
                    }
                  },
                  leading: const Icon(Icons.folder, color: Colors.blue),
                  title: Text(
                    path,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    '${pathApis.length} endpoint${pathApis.length != 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  children: sortedPathApis.length > 50
                      ? [
                          // For large lists, use a constrained ListView to prevent hanging
                          // Only visible items are built, preventing UI freeze
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 600),
                            child: ListView.builder(
                              shrinkWrap: true,
                              physics: const ClampingScrollPhysics(),
                              itemCount: sortedPathApis.length,
                              itemBuilder: (context, apiIndex) {
                                return _buildApiItem(sortedPathApis[apiIndex], apiProvider);
                              },
                            ),
                          ),
                        ]
                      : sortedPathApis.map((api) => _buildApiItem(api, apiProvider)).toList(),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddEditApiScreen(domain: widget.domain),
            ),
          ).then((_) {
            _sortedApisCache.clear(); // Clear cache when APIs change
            context.read<ApiProvider>().loadApisByDomain(widget.domain.id!);
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    Color color,
    bool selected,
    Function(bool) onSelected,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: onSelected,
        selectedColor: color.withOpacity(0.3),
        checkmarkColor: color,
        labelStyle: TextStyle(
          color: selected ? color : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(
          color: selected ? color : Colors.grey,
          width: selected ? 2 : 1,
        ),
      ),
    );
  }

  Widget _buildApiItem(Api api, ApiProvider apiProvider) {
    final path = _extractPath(api.apiEndpoint);
    Map<String, dynamic>? headers;
    try {
      headers = jsonDecode(api.headers) as Map<String, dynamic>?;
    } catch (e) {
      headers = null;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: _getMethodColor(api.method),
            width: 4,
          ),
        ),
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ExpansionTile(
        key: ValueKey('api_${api.id}_${api.apiEndpoint}'),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getMethodColor(api.method),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                api.method,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    api.apiName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    path,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.play_arrow, color: Colors.green),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ExecuteApiScreen(api: api),
                  ),
                );
              },
              tooltip: 'Execute',
            ),
            PopupMenuButton(
              icon: const Icon(Icons.more_vert),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddEditApiScreen(
                        api: api,
                        domain: widget.domain,
                      ),
                    ),
                  ).then((_) {
                    _sortedApisCache.clear(); // Clear cache when APIs change
                    apiProvider.loadApisByDomain(widget.domain.id!);
                  });
                } else if (value == 'delete') {
                  _showDeleteDialog(context, apiProvider, api);
                }
              },
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Full Endpoint', api.apiEndpoint, Icons.link),
                if (api.authType != null)
                  _buildDetailRow('Authentication', api.authType!, Icons.lock),
                if (headers != null && headers.isNotEmpty)
                  _buildDetailRow(
                    'Headers',
                    '${headers.length} header${headers.length != 1 ? 's' : ''}',
                    Icons.http,
                  ),
                if (api.bodyTemplate != null && api.bodyTemplate!.isNotEmpty)
                  _buildDetailRow('Has Body', 'Yes', Icons.description),
                _buildDetailRow(
                  'Created',
                  _formatDate(api.createdAt),
                  Icons.calendar_today,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontFamily: label == 'Full Endpoint' ? 'monospace' : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Widget _getMethodIcon(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return const Icon(Icons.get_app, color: Colors.green);
      case 'POST':
        return const Icon(Icons.add_circle, color: Colors.blue);
      case 'PUT':
        return const Icon(Icons.edit, color: Colors.orange);
      case 'PATCH':
        return const Icon(Icons.sync, color: Colors.purple);
      case 'DELETE':
        return const Icon(Icons.delete, color: Colors.red);
      default:
        return const Icon(Icons.http);
    }
  }

  Color _getMethodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return Colors.green;
      case 'POST':
        return Colors.blue;
      case 'PUT':
        return Colors.orange;
      case 'PATCH':
        return Colors.purple;
      case 'DELETE':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _showDeleteDialog(
    BuildContext context,
    ApiProvider provider,
    Api api,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete API'),
        content: Text('Are you sure you want to delete "${api.apiName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await provider.deleteApi(api.id!);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('API deleted')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

