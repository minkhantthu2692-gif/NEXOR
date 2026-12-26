import 'dart:convert';

import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_metadata.dart';
import '../domain/document_page.dart';
import '../domain/document_provenance.dart';
import '../domain/document_section.dart';
import '../domain/paragraph_alignment.dart';
import '../domain/text_run.dart';

/// Strict JSON codec for the canonical document model.
///
/// Encoding writes [currentSchemaVersion]. Version 1 payloads (paragraphs
/// without an `alignment` field) stay readable; paragraphs without an
/// alignment read as [ParagraphAlignment.start]. Version 2 adds an optional
/// paragraph `alignment` (`start`, `center`, or `end`), omitted from encoding
/// when it is the default `start`.
final class DocumentJsonCodec {
  const DocumentJsonCodec();

  static const int currentSchemaVersion = 2;

  static const Set<String> _documentKeys = <String>{
    'schemaVersion',
    'id',
    'metadata',
    'provenance',
    'pages',
    'sections',
  };
  static const Set<String> _metadataKeys = <String>{
    'title',
    'authors',
    'createdAt',
    'updatedAt',
  };
  static const Set<String> _provenanceKeys = <String>{
    'sourceType',
    'sourceFileName',
    'importedAt',
  };
  static const Set<String> _pageKeys = <String>{'id', 'label'};
  static const Set<String> _sectionKeys = <String>{'id', 'title', 'blocks'};
  static const Set<String> _paragraphV1Keys = <String>{
    'type',
    'id',
    'pageId',
    'runs',
  };
  static const Set<String> _paragraphV2Keys = <String>{
    'type',
    'id',
    'pageId',
    'alignment',
    'runs',
  };
  static const Set<String> _runKeys = <String>{'text'};

  String encode(Document document) => jsonEncode(toJson(document));

  Map<String, Object?> toJson(Document document) {
    return <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'id': document.id,
      'metadata': _metadataToJson(document.metadata),
      'provenance': _provenanceToJson(document.provenance),
      'pages': document.pages.map(_pageToJson).toList(growable: false),
      'sections': document.sections.map(_sectionToJson).toList(growable: false),
    };
  }

  Document decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (error) {
      throw InvalidDocumentException('malformed JSON: ${error.message}');
    }

    final root = _object(parsed, 'document');
    final schemaVersion = root['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidDocumentException('schemaVersion must be an integer');
    }
    if (schemaVersion != 1 && schemaVersion != currentSchemaVersion) {
      throw UnsupportedDocumentSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }
    _requireOnlyKeys(root, _documentKeys, 'document');

    return Document(
      id: _string(root, 'id', 'document'),
      metadata: _decodeMetadata(_required(root, 'metadata', 'document')),
      provenance: _decodeProvenance(_required(root, 'provenance', 'document')),
      pages: _decodePages(root),
      sections: _decodeSections(root, schemaVersion),
    );
  }

  static Map<String, Object?> _metadataToJson(DocumentMetadata metadata) {
    return <String, Object?>{
      'title': metadata.title,
      'authors': List<String>.of(metadata.authors),
      'createdAt': metadata.createdAt.toUtc().toIso8601String(),
      'updatedAt': metadata.updatedAt.toUtc().toIso8601String(),
    };
  }

  static Map<String, Object?> _provenanceToJson(
    DocumentProvenance provenance,
  ) {
    return <String, Object?>{
      'sourceType': switch (provenance.source) {
        DocumentSourceType.created => 'created',
        DocumentSourceType.imported => 'imported',
        DocumentSourceType.scanned => 'scanned',
        DocumentSourceType.derived => 'derived',
      },
      if (provenance.sourceFileName != null)
        'sourceFileName': provenance.sourceFileName,
      if (provenance.importedAt != null)
        'importedAt': provenance.importedAt!.toUtc().toIso8601String(),
    };
  }

  static Map<String, Object?> _pageToJson(DocumentPage page) {
    return <String, Object?>{
      'id': page.id,
      if (page.label != null) 'label': page.label,
    };
  }

  static Map<String, Object?> _sectionToJson(DocumentSection section) {
    return <String, Object?>{
      'id': section.id,
      if (section.title != null) 'title': section.title,
      'blocks': section.blocks.map(_blockToJson).toList(growable: false),
    };
  }

  static Map<String, Object?> _blockToJson(DocumentBlock block) {
    return switch (block) {
      ParagraphBlock() => <String, Object?>{
          'type': 'paragraph',
          'id': block.id,
          if (block.pageId != null) 'pageId': block.pageId,
          if (block.alignment != ParagraphAlignment.start)
            'alignment': block.alignment.name,
          'runs': block.runs.map(_runToJson).toList(growable: false),
        },
    };
  }

  static Map<String, Object?> _runToJson(TextRun run) {
    return <String, Object?>{'text': run.text};
  }

  static DocumentMetadata _decodeMetadata(Object? value) {
    final object = _object(value, 'metadata');
    _requireOnlyKeys(object, _metadataKeys, 'metadata');
    final rawAuthors = _array(
      _required(object, 'authors', 'metadata'),
      'metadata.authors',
    );
    final authors = <String>[];
    for (var i = 0; i < rawAuthors.length; i++) {
      final author = rawAuthors[i];
      if (author is! String) {
        throw InvalidDocumentException(
          'metadata.authors[$i] must be a string',
        );
      }
      authors.add(author);
    }
    return DocumentMetadata(
      title: _string(object, 'title', 'metadata'),
      authors: authors,
      createdAt: _dateTime(object, 'createdAt', 'metadata'),
      updatedAt: _dateTime(object, 'updatedAt', 'metadata'),
    );
  }

  static DocumentProvenance _decodeProvenance(Object? value) {
    final object = _object(value, 'provenance');
    _requireOnlyKeys(object, _provenanceKeys, 'provenance');
    final sourceType = _string(object, 'sourceType', 'provenance');
    final source = switch (sourceType) {
      'created' => DocumentSourceType.created,
      'imported' => DocumentSourceType.imported,
      'scanned' => DocumentSourceType.scanned,
      'derived' => DocumentSourceType.derived,
      _ => throw InvalidDocumentException(
          'provenance.sourceType has unsupported value: $sourceType',
        ),
    };
    final importedAtValue = object['importedAt'];
    final importedAt = importedAtValue == null
        ? null
        : _dateTime(object, 'importedAt', 'provenance');
    return DocumentProvenance(
      source: source,
      sourceFileName: _optionalString(
        object,
        'sourceFileName',
        'provenance',
      ),
      importedAt: importedAt,
    );
  }

  static List<DocumentPage> _decodePages(Map<String, Object?> root) {
    final rawPages = _array(
      _required(root, 'pages', 'document'),
      'document.pages',
    );
    final pages = <DocumentPage>[];
    for (var i = 0; i < rawPages.length; i++) {
      final context = 'document.pages[$i]';
      final object = _object(rawPages[i], context);
      _requireOnlyKeys(object, _pageKeys, context);
      pages.add(
        DocumentPage(
          id: _string(object, 'id', context),
          label: _optionalString(object, 'label', context),
        ),
      );
    }
    return pages;
  }

  static List<DocumentSection> _decodeSections(
    Map<String, Object?> root,
    int schemaVersion,
  ) {
    final rawSections = _array(
      _required(root, 'sections', 'document'),
      'document.sections',
    );
    final sections = <DocumentSection>[];
    for (var i = 0; i < rawSections.length; i++) {
      final context = 'document.sections[$i]';
      final object = _object(rawSections[i], context);
      _requireOnlyKeys(object, _sectionKeys, context);
      sections.add(
        DocumentSection(
          id: _string(object, 'id', context),
          title: _optionalString(object, 'title', context),
          blocks: _decodeBlocks(object, context, schemaVersion),
        ),
      );
    }
    return sections;
  }

  static List<DocumentBlock> _decodeBlocks(
    Map<String, Object?> section,
    String sectionContext,
    int schemaVersion,
  ) {
    final context = '$sectionContext.blocks';
    final rawBlocks = _array(
      _required(section, 'blocks', sectionContext),
      context,
    );
    final blocks = <DocumentBlock>[];
    for (var i = 0; i < rawBlocks.length; i++) {
      blocks.add(_decodeBlock(rawBlocks[i], '$context[$i]', schemaVersion));
    }
    return blocks;
  }

  static DocumentBlock _decodeBlock(
    Object? value,
    String context,
    int schemaVersion,
  ) {
    final object = _object(value, context);
    final type = _string(object, 'type', context);
    if (type != 'paragraph') {
      throw InvalidDocumentException(
        '$context.type has unsupported value: $type',
      );
    }
    _requireOnlyKeys(
      object,
      schemaVersion == 1 ? _paragraphV1Keys : _paragraphV2Keys,
      context,
    );
    final alignment = schemaVersion == 1
        ? ParagraphAlignment.start
        : _decodeAlignment(object, context);
    final rawRuns = _array(
      _required(object, 'runs', context),
      '$context.runs',
    );
    final runs = <TextRun>[];
    for (var i = 0; i < rawRuns.length; i++) {
      final runContext = '$context.runs[$i]';
      final runObject = _object(rawRuns[i], runContext);
      _requireOnlyKeys(runObject, _runKeys, runContext);
      runs.add(TextRun(text: _string(runObject, 'text', runContext)));
    }
    return ParagraphBlock(
      id: _string(object, 'id', context),
      pageId: _optionalString(object, 'pageId', context),
      alignment: alignment,
      runs: runs,
    );
  }

  static ParagraphAlignment _decodeAlignment(
    Map<String, Object?> object,
    String context,
  ) {
    final value = object['alignment'];
    if (value == null) {
      return ParagraphAlignment.start;
    }
    if (value is! String) {
      throw InvalidDocumentException(
        '$context.alignment must be a string or null',
      );
    }
    return switch (value) {
      'start' => ParagraphAlignment.start,
      'center' => ParagraphAlignment.center,
      'end' => ParagraphAlignment.end,
      _ => throw InvalidDocumentException(
          '$context.alignment has unsupported value: $value',
        ),
    };
  }

  static Map<String, Object?> _object(Object? value, String context) {
    if (value is Map<String, Object?>) {
      return value;
    }
    throw InvalidDocumentException('$context must be a JSON object');
  }

  static List<Object?> _array(Object? value, String context) {
    if (value is List<Object?>) {
      return value;
    }
    throw InvalidDocumentException('$context must be a JSON array');
  }

  static Object? _required(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    if (!object.containsKey(key)) {
      throw InvalidDocumentException(
        '$context is missing required field "$key"',
      );
    }
    return object[key];
  }

  static String _string(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final value = _required(object, key, context);
    if (value is String) {
      return value;
    }
    throw InvalidDocumentException('$context.$key must be a string');
  }

  static String? _optionalString(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final value = object[key];
    if (value == null) {
      return null;
    }
    if (value is String) {
      return value;
    }
    throw InvalidDocumentException('$context.$key must be a string or null');
  }

  static DateTime _dateTime(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final raw = _string(object, key, context);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null || !parsed.isUtc) {
      throw InvalidDocumentException(
        '$context.$key must be an ISO-8601 UTC timestamp',
      );
    }
    return parsed.toUtc();
  }

  static void _requireOnlyKeys(
    Map<String, Object?> object,
    Set<String> allowed,
    String context,
  ) {
    for (final key in object.keys) {
      if (!allowed.contains(key)) {
        throw InvalidDocumentException('$context has unknown field "$key"');
      }
    }
  }
}
