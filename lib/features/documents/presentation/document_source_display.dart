import 'package:flutter/material.dart';

import '../domain/document_provenance.dart';

String documentSourceLabel(DocumentSourceType source) {
  return switch (source) {
    DocumentSourceType.created => 'Created',
    DocumentSourceType.imported => 'Imported',
    DocumentSourceType.scanned => 'Scanned',
    DocumentSourceType.derived => 'Derived',
  };
}

IconData documentSourceIcon(DocumentSourceType source) {
  return switch (source) {
    DocumentSourceType.created => Icons.description_outlined,
    DocumentSourceType.imported => Icons.upload_file_outlined,
    DocumentSourceType.scanned => Icons.document_scanner_outlined,
    DocumentSourceType.derived => Icons.account_tree_outlined,
  };
}
