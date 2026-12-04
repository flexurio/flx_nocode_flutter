import 'package:flutter/foundation.dart';
import 'package:flx_nocode_flutter/core/network/models/http_data.dart';
import 'package:flx_nocode_flutter/features/layout_form/domain/form_submit_workflow.dart';
import 'package:flx_nocode_flutter/src/app/bloc/entity/entity_controller.dart';

class HttpAction implements WorkflowAction {
  final String name;
  final HttpData http;
  final RetryPolicy? retry;

  /// If provided, will save result into ctx.http[name] automatically.
  /// Additionally supports "save_result_to": "http.some_name"
  /// but the canonical storage is ctx.http[name].
  final String? saveResultTo;

  const HttpAction({
    required this.name,
    required this.http,
    this.retry,
    this.saveResultTo,
  });

  factory HttpAction.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString();
    final httpJson = json['http'];
    if (httpJson is! Map) {
      throw const WorkflowConfigurationException(
        '"http" action must include an "http" object.',
      );
    }
    final retryJson = json['retry'] as Map?;
    return HttpAction(
      name:
          name.isEmpty ? 'http_${DateTime.now().microsecondsSinceEpoch}' : name,
      http: HttpData.fromJson(Map<String, dynamic>.from(httpJson)),
      retry: retryJson == null
          ? null
          : RetryPolicy.fromJson(
              Map<String, dynamic>.from(retryJson),
            ),
      saveResultTo:
          (json['save_result_to'] ?? json['saveResultTo'])?.toString(),
    );
  }

  @override
  Future<void> execute(WorkflowContext ctx, UiBridge ui) async {
    int attempt = 0;
    final actionLabel = name.isEmpty ? 'http' : name;
    while (true) {
      try {
        final resolvedHeaders = Template.resolve(http.headers, ctx);
        if (resolvedHeaders is! Map) {
          throw const WorkflowExecutionException(
            'HTTP headers must resolve to an object.',
          );
        }

        final resolvedBody = Template.resolve(http.body, ctx);
        if (resolvedBody != null &&
            resolvedBody is! Map &&
            resolvedBody is! List) {
          throw const WorkflowExecutionException(
            'HTTP body must resolve to a JSON object or array.',
          );
        }

        final Object? normalizedBody = resolvedBody == null
            ? null
            : HttpData.normalizeBody(resolvedBody);

        if (http.useFormData && normalizedBody is List) {
          throw const WorkflowExecutionException(
            'use_form_data cannot be enabled when HTTP body is a JSON array.',
          );
        }

        if (EntityController.enableLog) {
          debugPrint('    [HttpAction] Resolved Body: $normalizedBody');
        }

        final headersMap = resolvedHeaders.map<String, String>(
          (k, v) => MapEntry(k.toString(), '$v'),
        );

        // Auto-inject X-Signature-Token if present in context signature and not explicitly set
        final sigToken = ctx.signature['token'] ?? ctx.signature['signature_token'];
        if (sigToken != null &&
            sigToken.toString().isNotEmpty &&
            !headersMap.containsKey('X-Signature-Token') &&
            !headersMap.containsKey('x-signature-token')) {
          headersMap['X-Signature-Token'] = sigToken.toString();
        }

        final resolved = HttpData(
          method:
              Template.resolve(http.method, ctx)?.toString().toUpperCase() ??
                  http.method.toUpperCase(),
          url: Template.resolve(http.url, ctx)?.toString() ?? http.url,
          headers: headersMap,
          body: normalizedBody,
          useFormData: http.useFormData,
          mockEnabled: http.mockEnabled,
          mockData: Template.resolve(http.mockData, ctx),
          errorMessagePath: http.errorMessagePath,
        );

        ui.log('Executing "$actionLabel":');
        ui.log('  > Method: ${resolved.method}');
        ui.log('  > URL: ${resolved.url}');
        // Only log body if not empty
        if (resolved.hasBody) {
          ui.log('  > Body: ${resolved.body}');
        }

        if (resolved.url.isEmpty) {
          throw WorkflowExecutionException(
            'HTTP "$actionLabel" is missing a valid URL.',
          );
        }

        final result = await ctx.httpExecutor.execute(resolved);

        // Save by name (primary)
        ctx.http[actionLabel] = result;

        // Optional secondary save path: "http.xxx"
        if (saveResultTo != null && saveResultTo!.startsWith('http.')) {
          final alias = saveResultTo!.substring('http.'.length);
          ctx.http[alias] = result;
        }

        // If HTTP is not success, throw to let try/catch handle it.
        if (!result.isSuccess) {
          throw Exception('HTTP $name failed with status ${result.status}');
        }
        ctx.lastData = result.data;
        return;
      } catch (e) {
        String cleanMessage = e.toString();
        if (e is WorkflowException) {
          cleanMessage = e.message;
        } else if (e is Exception) {
          cleanMessage = e.toString();
          bool changed = true;
          while (changed) {
            final original = cleanMessage;
            cleanMessage = cleanMessage
                .replaceFirst(RegExp(r'^[a-zA-Z]+Exception:\s*'), '')
                .replaceFirst(RegExp(r'^Exception:\s*'), '')
                .replaceFirst(RegExp(r'^ApiException:\s*'), '')
                .replaceFirst(RegExp(r'^[0-9]+::\s*'), '')
                .trim();
            changed = (original != cleanMessage);
          }
        }
        ui.log('⚠️ Attempt ${attempt + 1} failed: $cleanMessage');
        attempt++;
        if (retry == null || attempt > retry!.max) {
          if (e is WorkflowException) rethrow;
          throw WorkflowExecutionException(
            cleanMessage,
            cause: e,
          );
        }
        ui.log('Retrying in ${retry!.delayMs}ms...');
        await Future.delayed(Duration(milliseconds: retry!.delayMs));
      }
    }
  }
}
