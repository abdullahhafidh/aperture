import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:open_filex/open_filex.dart';
import '../models/domain.dart';
import '../models/api.dart';
import '../models/domain_api_map.dart';
import '../services/database_service.dart';

class ExportService {
  final DatabaseService _databaseService = DatabaseService();

  Future<String?> exportToExcel() async {
    try {
      // Get all data
      final domains = await _databaseService.getAllDomains();
      final apis = await _databaseService.getAllApis();
      final allMappings = <DomainApiMap>[];
      
      for (final domain in domains) {
        if (domain.id != null) {
          final mappings = await _databaseService.getMappingsByDomainId(domain.id!);
          allMappings.addAll(mappings);
        }
      }

      // Create Excel workbook
      final excel = Excel.createExcel();
      excel.delete('Sheet1'); // Delete default sheet

      // Create Domains sheet
      final domainsSheet = excel['Domains'];
      _createDomainsSheet(domainsSheet, domains);

      // Create APIs sheet
      final apisSheet = excel['APIs'];
      _createApisSheet(apisSheet, apis);

      // Create Mappings sheet
      final mappingsSheet = excel['Domain-API Mappings'];
      _createMappingsSheet(mappingsSheet, allMappings);

      // Save file
      final bytes = excel.save();
      if (bytes != null) {
        if (kIsWeb) {
          // For web, return bytes for download
          _downloadWebFile(bytes);
          return 'web_export';
        } else {
          // For mobile/desktop
          final directory = await getApplicationDocumentsDirectory();
          final filePath = '${directory.path}/aperture_export_${DateTime.now().millisecondsSinceEpoch}.xlsx';
          final file = File(filePath);
          await file.writeAsBytes(bytes);
          return filePath;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error exporting to Excel: $e');
      rethrow;
    }
  }

  void _createDomainsSheet(Sheet sheet, List<Domain> domains) {
    // Headers
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).value = TextCellValue('ID');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 0)).value = TextCellValue('Domain');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0)).value = TextCellValue('Created At');

    // Data
    for (int i = 0; i < domains.length; i++) {
      final domain = domains[i];
      final row = i + 1;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue((domain.id ?? '').toString());
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(domain.domain);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(domain.createdAt.toIso8601String());
    }
  }

  void _createApisSheet(Sheet sheet, List<Api> apis) {
    // Headers
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).value = TextCellValue('ID');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 0)).value = TextCellValue('API Name');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0)).value = TextCellValue('API Endpoint');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: 0)).value = TextCellValue('Method');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: 0)).value = TextCellValue('Auth Type');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: 0)).value = TextCellValue('Auth Key');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: 0)).value = TextCellValue('Headers (JSON)');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: 0)).value = TextCellValue('Body Template (JSON)');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: 0)).value = TextCellValue('Created At');

    // Data
    for (int i = 0; i < apis.length; i++) {
      final api = apis[i];
      final row = i + 1;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue((api.id ?? '').toString());
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(api.apiName);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(api.apiEndpoint);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(api.method);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(api.authType ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = TextCellValue(api.authKey ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = TextCellValue(api.headers);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row)).value = TextCellValue(api.bodyTemplate ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row)).value = TextCellValue(api.createdAt.toIso8601String());
    }
  }

  void _createMappingsSheet(Sheet sheet, List<DomainApiMap> mappings) {
    // Headers
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).value = TextCellValue('ID');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 0)).value = TextCellValue('Domain ID');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0)).value = TextCellValue('API ID');
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: 0)).value = TextCellValue('Created At');

    // Data
    for (int i = 0; i < mappings.length; i++) {
      final mapping = mappings[i];
      final row = i + 1;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue((mapping.id ?? '').toString());
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = IntCellValue(mapping.domainId);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = IntCellValue(mapping.apiId);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(mapping.createdAt.toIso8601String());
    }
  }

  void _downloadWebFile(List<int> bytes) {
    // Web download will be handled by the UI layer using share_plus or similar
    // For now, this is a placeholder
    debugPrint('Web download not implemented yet');
  }

  Future<void> openFile(String filePath) async {
    if (!kIsWeb) {
      try {
        await OpenFilex.open(filePath);
      } catch (e) {
        debugPrint('Error opening file: $e');
      }
    }
  }
}
