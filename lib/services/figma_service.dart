import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';
import '../models/figma_node.dart';

class FigmaServiceException implements Exception {
  final String message;
  final int? statusCode;
  FigmaServiceException(this.message, {this.statusCode});

  @override
  String toString() => 'FigmaServiceException: $message (status: $statusCode)';
}

class FigmaFileInfo {
  final String name;
  final List<FigmaPage> pages;
  FigmaFileInfo({required this.name, required this.pages});
}

class FigmaPage {
  final String id;
  final String name;
  final List<FigmaFrameSummary> frames;
  FigmaPage({required this.id, required this.name, required this.frames});
}

class FigmaFrameSummary {
  final String id;
  final String name;
  FigmaFrameSummary({required this.id, required this.name});
}

class FigmaService {
  final String token;

  FigmaService({required this.token});

  Map<String, String> get _headers => {
        'X-Figma-Token': token,
        'Content-Type': 'application/json',
      };

  /// Parse a Figma URL to extract file key and optional node ID
  static ({String fileKey, String? nodeId}) parseUrl(String url) {
    // Formats:
    // https://www.figma.com/file/KEY/Title?node-id=X%3AY
    // https://www.figma.com/design/KEY/Title?node-id=X-Y
    final uri = Uri.tryParse(url);
    if (uri == null) throw FigmaServiceException('Invalid URL');

    final segments = uri.pathSegments;
    final fileIdx = segments.indexWhere((s) => s == 'file' || s == 'design');
    if (fileIdx == -1 || fileIdx + 1 >= segments.length) {
      throw FigmaServiceException('Could not extract file key from URL');
    }

    final fileKey = segments[fileIdx + 1];
    final nodeId = uri.queryParameters['node-id']?.replaceAll('-', ':');

    return (fileKey: fileKey, nodeId: nodeId);
  }

  /// Fetch file metadata and list of frames per page
  Future<FigmaFileInfo> fetchFileInfo(String fileKey) async {
    final url = Uri.parse('${AppConstants.figmaApiBase}/files/$fileKey?depth=2');
    final response = await http.get(url, headers: _headers);

    if (response.statusCode == 403) {
      throw FigmaServiceException('Invalid Figma token or no access to file', statusCode: 403);
    }
    if (response.statusCode == 404) {
      throw FigmaServiceException('File not found', statusCode: 404);
    }
    if (response.statusCode != 200) {
      throw FigmaServiceException('Figma API error', statusCode: response.statusCode);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final fileName = data['name'] as String? ?? 'Untitled';
    final document = data['document'] as Map<String, dynamic>;
    final pagesJson = document['children'] as List? ?? [];

    final pages = pagesJson.map((pageJson) {
      final page = pageJson as Map<String, dynamic>;
      final frames = (page['children'] as List? ?? [])
          .where((n) => (n['type'] == 'FRAME' || n['type'] == 'COMPONENT'))
          .map((n) => FigmaFrameSummary(id: n['id'], name: n['name']))
          .toList();
      return FigmaPage(
        id: page['id'],
        name: page['name'],
        frames: frames,
      );
    }).toList();

    return FigmaFileInfo(name: fileName, pages: pages);
  }

  /// Fetch full node tree for a specific node/frame
  Future<FigmaNode> fetchNode(String fileKey, String nodeId) async {
    final encodedId = Uri.encodeComponent(nodeId);
    final url = Uri.parse(
        '${AppConstants.figmaApiBase}/files/$fileKey/nodes?ids=$encodedId&geometry=paths');
    final response = await http.get(url, headers: _headers);

    if (response.statusCode != 200) {
      throw FigmaServiceException(
        'Failed to fetch node',
        statusCode: response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final nodes = data['nodes'] as Map<String, dynamic>;
    final nodeData = nodes[nodeId] as Map<String, dynamic>?;

    if (nodeData == null) {
      throw FigmaServiceException('Node not found in response');
    }

    return FigmaNode.fromJson(nodeData['document'] as Map<String, dynamic>);
  }

  /// Fetch all local styles (colors + text) from a file
  Future<Map<String, dynamic>> fetchStyles(String fileKey) async {
    final url = Uri.parse('${AppConstants.figmaApiBase}/files/$fileKey/styles');
    final response = await http.get(url, headers: _headers);

    if (response.statusCode != 200) return {};

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data;
  }

  /// Validate token by hitting /me endpoint
  Future<String> validateToken() async {
    final url = Uri.parse('${AppConstants.figmaApiBase}/me');
    final response = await http.get(url, headers: _headers);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['handle'] ?? data['email'] ?? 'Valid';
    }
    throw FigmaServiceException('Invalid token', statusCode: response.statusCode);
  }
}
