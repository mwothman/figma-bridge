import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class ExportService {
  /// Opens a save dialog and writes the code to the selected file.
  /// Returns true if saved successfully, false if cancelled or failed.
  Future<bool> saveToFile({
    required String code,
    required String suggestedFileName,
    required BuildContext context,
  }) async {
    try {
      final bytes = Uint8List.fromList(code.codeUnits);

      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Flutter Screen File',
        fileName: suggestedFileName,
        type: FileType.custom,
        allowedExtensions: ['dart'],
        bytes: bytes,
      );

      return result != null;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
      return false;
    }
  }
}
