import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/dracula.dart';
import 'package:flutter_highlight/themes/github.dart';
import '../models/api.dart';
import '../services/http_service.dart';
import 'api_call_history_screen.dart';

class ExecuteApiScreen extends StatefulWidget {
  final Api api;

  const ExecuteApiScreen({super.key, required this.api});

  @override
  State<ExecuteApiScreen> createState() => _ExecuteApiScreenState();
}

class _ExecuteApiScreenState extends State<ExecuteApiScreen> {
  final HttpService _httpService = HttpService();
  bool _isLoading = false;
  ApiResponse? _response;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(widget.api.apiName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text(widget.api.apiEndpoint, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.normal), overflow: TextOverflow.ellipsis),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded, color: Colors.green, size: 30),
              onPressed: _isLoading ? null : _executeApi,
              tooltip: 'Execute API',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Request', icon: Icon(Icons.send_rounded, size: 18)),
              Tab(text: 'Response', icon: Icon(Icons.html_rounded, size: 18)),
              Tab(text: 'History', icon: Icon(Icons.history_rounded, size: 18)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildRequestSection(),
            _buildResponseSection(),
            ApiCallHistoryScreen(apiId: widget.api.id),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestSection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            'Method',
            widget.api.method,
            _getMethodColor(widget.api.method),
          ),
          const SizedBox(height: 12),
          _buildInfoCard(
            'Endpoint',
            widget.api.apiEndpoint,
            Colors.blue,
          ),
          if (widget.api.headers.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildHeadersCard(),
          ],
          if (widget.api.bodyTemplate != null &&
              widget.api.bodyTemplate!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildBodyCard(),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeadersCard() {
    Map<String, dynamic> headers = {};
    try {
      headers = jsonDecode(widget.api.headers) as Map<String, dynamic>;
    } catch (e) {
      // Invalid JSON
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Headers',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...headers.entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${entry.key}:',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          entry.value.toString(),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildBodyCard() {
    String formattedBody = widget.api.bodyTemplate!;
    try {
      final json = jsonDecode(formattedBody);
      formattedBody = const JsonEncoder.withIndent('  ').convert(json);
    } catch (e) {
      // Not valid JSON, use as-is
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Request Body',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: formattedBody));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied to clipboard')),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: SelectableText(
                formattedBody,
                style: const TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseSection() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_response == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.rocket_launch_rounded,
              size: 80,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            ),
            const SizedBox(height: 24),
            Text(
              'Ready to execute',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Tap the play button to send request'),
          ],
        ),
      );
    }

    return Column(
      children: [
        _buildResponseMetrics(),
        Expanded(child: _buildResponseContent()),
      ],
    );
  }

  Widget _buildResponseMetrics() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _getStatusColor(_response!.statusCode);

    return Container(
      padding: const EdgeInsets.all(16),
      color: statusColor.withOpacity(0.1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricItem('Status', '${_response!.statusCode}', statusColor),
          _buildMetricItem('Time', '${_response!.durationMs}ms', Colors.blue),
          _buildMetricItem('Size', _formatSize(_response!.contentSize), Colors.orange),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(int statusCode) {
    if (statusCode >= 200 && statusCode < 300) return Colors.green;
    if (statusCode >= 300 && statusCode < 400) return Colors.blue;
    if (statusCode >= 400 && statusCode < 500) return Colors.orange;
    if (statusCode >= 500) return Colors.red;
    return Colors.grey;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Widget _buildResponseContent() {
    String formattedBody = _response!.body;
    bool isJson = false;
    try {
      final json = jsonDecode(formattedBody);
      formattedBody = const JsonEncoder.withIndent('  ').convert(json);
      isJson = true;
    } catch (e) {
      // Not valid JSON
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_response!.headers.isNotEmpty) ...[
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: const Text('Response Headers', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                tilePadding: EdgeInsets.zero,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: _response!.headers.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text('${entry.key}:', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(entry.value, style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Response Body', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: formattedBody));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied to clipboard')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0d1117) : const Color(0xFFf6f8fa),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: isJson
                  ? HighlightView(
                      formattedBody,
                      language: 'json',
                      theme: isDark ? draculaTheme : githubTheme,
                      padding: const EdgeInsets.all(12),
                      textStyle: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(
                        formattedBody,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getMethodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return Colors.green;
      case 'POST':
        return Colors.blue;
      case 'PUT':
        return Colors.orange;
      case 'DELETE':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _executeApi() async {
    setState(() {
      _isLoading = true;
      _response = null;
    });

    try {
      final response = await _httpService.executeApi(widget.api);
      setState(() {
        _response = response;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _response = ApiResponse(
          statusCode: 0,
          headers: {},
          body: 'Error executing API: ${e.toString()}',
          isSuccess: false,
        );
        _isLoading = false;
      });
    }
  }
}

