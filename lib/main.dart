
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ApiTesterApp());
}

const bg = Color(0xFF080F1D);
const panel = Color(0xFF111B2C);
const borderColor = Color(0xFF293954);
const blue = Color(0xFF1677F9);
const muted = Color(0xFF9BAAC2);

class ApiTesterApp extends StatelessWidget {
  const ApiTesterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'API Tester',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          hintStyle: const TextStyle(color: muted),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: blue, width: 1.5),
          ),
        ),
      ),
      home: const ApiHome(),
    );
  }
}

class ApiHome extends StatefulWidget {
  const ApiHome({super.key});

  @override
  State<ApiHome> createState() => _ApiHomeState();
}

class _ApiHomeState extends State<ApiHome> {
  final urlController = TextEditingController();
  final paramsController = TextEditingController();

  String method = 'GET';
  String previewMode = 'JSON';

  bool loading = false;

  int? statusCode;
  int duration = 0;
  int responseSize = 0;

  String responseText = '';
  dynamic responseData;
  bool isJson = false;

  final methods = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'];

  Future<void> sendRequest() async {
    final url = urlController.text.trim();

    if (url.isEmpty) return;

    setState(() {
      loading = true;
      responseText = '';
      responseData = null;
      statusCode = null;
      isJson = false;
    });

    final stopwatch = Stopwatch()..start();
    final client = http.Client();

    try {
      Uri uri = Uri.parse(url);

      if (!uri.hasScheme ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        throw Exception('Enter a valid HTTP or HTTPS URL.');
      }

      final params = paramsController.text.trim();

      if (params.isNotEmpty) {
        final parsedParams = Uri.splitQueryString(params);

        uri = uri.replace(
          queryParameters: {
            ...uri.queryParameters,
            ...parsedParams,
          },
        );
      }

      final request = http.Request(method, uri);

      request.headers['Accept'] = 'application/json';

      final streamedResponse = await client.send(request);

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      stopwatch.stop();

      final body = utf8.decode(
        response.bodyBytes,
        allowMalformed: true,
      );

      dynamic decoded;
      bool jsonValid = false;

      try {
        decoded = jsonDecode(body);
        jsonValid = true;
      } catch (_) {
        decoded = null;
      }

      if (!mounted) return;

      setState(() {
        statusCode = response.statusCode;
        duration = stopwatch.elapsedMilliseconds;
        responseSize = response.bodyBytes.length;

        responseText = body;
        responseData = decoded;
        isJson = jsonValid;

        previewMode = 'JSON';
      });
    } catch (e) {
      stopwatch.stop();

      if (!mounted) return;

      setState(() {
        responseText = e.toString();
        duration = stopwatch.elapsedMilliseconds;
      });
    } finally {
      client.close();

      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  String get statusLabel {
    if (statusCode == null) return 'NO RESPONSE';

    if (statusCode! >= 200 && statusCode! < 300) {
      return '$statusCode SUCCESS';
    }

    if (statusCode! >= 300 && statusCode! < 400) {
      return '$statusCode REDIRECT';
    }

    if (statusCode! >= 400) {
      return '$statusCode ERROR';
    }

    return '$statusCode';
  }

  Color get statusColor {
    if (statusCode == null) return muted;

    if (statusCode! >= 200 && statusCode! < 300) {
      return Colors.greenAccent;
    }

    if (statusCode! >= 400) {
      return Colors.redAccent;
    }

    return Colors.orangeAccent;
  }

  String get formattedSize {
    if (responseSize < 1024) return '$responseSize B';

    return '${(responseSize / 1024).toStringAsFixed(2)} KB';
  }

  @override
  void dispose() {
    urlController.dispose();
    paramsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        titleSpacing: 20,
        title: const Row(
          children: [
            Icon(Icons.code, color: blue, size: 32),
            SizedBox(width: 12),
            Text(
              'API TESTER',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // REQUEST URL

            Row(
              children: [
               SizedBox(
  width: 105,
  child: DropdownButtonFormField<String>(
    isExpanded: true,
    value: method,
    decoration: const InputDecoration(
      contentPadding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 14,
      ),
    ),
    items: methods.map((m) {
      return DropdownMenuItem(
        value: m,
        child: Text(
          m,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }).toList(),
    onChanged: loading
        ? null
        : (value) {
            if (value != null) {
              setState(() => method = value);
            }
          },
  ),
),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: urlController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => sendRequest(),
                    decoration: const InputDecoration(
                      hintText: 'Enter API URL...',
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // PARAMETERS

            const Row(
              children: [
                Icon(Icons.tune, color: blue, size: 22),
                SizedBox(width: 10),
                Text(
                  'Parameters (Optional)',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            TextField(
              controller: paramsController,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                hintText: 'page=1&limit=10',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 18),

            // SEND BUTTON

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: loading ? null : sendRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded),
                          SizedBox(width: 12),
                          Text(
                            'SEND REQUEST',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 25),

            // RESPONSE HEADER

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: panel,
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        color: blue,
                        size: 10,
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'RESPONSE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const Spacer(),
                      if (statusCode != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 18,
                        color: muted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$duration ms',
                        style: const TextStyle(color: muted),
                      ),
                      const SizedBox(width: 20),
                      const Icon(
                        Icons.storage_outlined,
                        size: 18,
                        color: muted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedSize,
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  // JSON / PRETTY SELECTOR

                  Row(
                    children: [
                      previewTab('JSON'),
                      const SizedBox(width: 8),
                      previewTab('Pretty'),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Copy response',
                        onPressed: responseText.isEmpty
                            ? null
                            : () {
                                Clipboard.setData(
                                  ClipboardData(text: responseText),
                                );
                              },
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 19,
                        ),
                      ),
                    ],
                  ),

                  const Divider(color: borderColor),

                  // RESPONSE PREVIEW

                  if (responseText.isEmpty)
                    const SizedBox(
                      height: 170,
                      child: Center(
                        child: Text(
                          'Your API response will appear here.',
                          style: TextStyle(color: muted),
                        ),
                      ),
                    )
                  else if (previewMode == 'Pretty' && isJson)
                    JsonTree(value: responseData)
                  else
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(
                        minHeight: 170,
                        maxHeight: 480,
                      ),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          isJson
                              ? const JsonEncoder.withIndent('  ')
                                  .convert(responseData)
                              : responseText,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            height: 1.6,
                            color: Color(0xFF80D8FF),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget previewTab(String title) {
    final selected = previewMode == title;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        setState(() => previewMode = title);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: selected
              ? blue.withOpacity(0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? blue : borderColor,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.lightBlueAccent : muted,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// EXPANDABLE JSON TREE VIEW

class JsonTree extends StatelessWidget {
  final dynamic value;

  const JsonTree({
    super.key,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 480),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        child: JsonNode(
          label: 'Response',
          value: value,
          root: true,
        ),
      ),
    );
  }
}

class JsonNode extends StatelessWidget {
  final String label;
  final dynamic value;
  final bool root;

  const JsonNode({
    super.key,
    required this.label,
    required this.value,
    this.root = false,
  });

  bool get isObject => value is Map;

  bool get isArray => value is List;

  bool get isExpandable => isObject || isArray;

  String get summary {
    if (isObject) return '{ ${value.length} fields }';
    if (isArray) return '[ ${value.length} items ]';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (!isExpandable) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              flex: 2,
              child: Text(
                root ? '' : '$label:',
                style: const TextStyle(
                  color: Color(0xFF55C8FF),
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 3,
              child: Text(
                value is String
                    ? '"$value"'
                    : value?.toString() ?? 'null',
                style: TextStyle(
                  color: value is String
                      ? const Color(0xFF9CDC85)
                      : value == null
                          ? Colors.orangeAccent
                          : const Color(0xFFFFCA70),
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final entries = isObject
        ? (value as Map).entries.toList()
        : (value as List).asMap().entries.toList();

    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        splashColor: blue.withOpacity(0.08),
      ),
      child: ExpansionTile(
        key: PageStorageKey('$label-${root ? 'root' : 'child'}'),
        initiallyExpanded: root,
        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
        childrenPadding: const EdgeInsets.only(left: 12),
        iconColor: blue,
        collapsedIconColor: muted,
        title: Row(
          children: [
            Text(
              root ? 'Response' : '$label:',
              style: const TextStyle(
                color: Color(0xFF55C8FF),
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              summary,
              style: const TextStyle(
                color: muted,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
          ],
        ),
        children: entries.map((entry) {
          return JsonNode(
            label: entry.key.toString(),
            value: entry.value,
          );
        }).toList(),
      ),
    );
  }
}
