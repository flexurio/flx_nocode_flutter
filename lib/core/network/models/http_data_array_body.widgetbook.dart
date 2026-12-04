import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flx_nocode_flutter/core/network/models/http_data.dart';
import 'package:flx_nocode_flutter/features/layout_form/domain/form_submit_workflow.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart';

/// Interactive Widgetbook showcase for testing JSON Array (`[{...}]`) HTTP bodies
/// in both single-entry (`body: [{...}]`) and dynamic batch (`set_var` + `loop`
/// + `append_var` -> `body: "{{ vars.journal_payload }}"`) modes.
class HttpDataArrayBodyShowcase extends StatefulWidget {
  const HttpDataArrayBodyShowcase({super.key});

  @override
  State<HttpDataArrayBodyShowcase> createState() =>
      _HttpDataArrayBodyShowcaseState();
}

class _HttpDataArrayBodyShowcaseState extends State<HttpDataArrayBodyShowcase> {
  final _deptCtrl = TextEditingController(text: 'GMF');
  final _coaCtrl = TextEditingController(text: '40320');
  final _debitCtrl = TextEditingController(text: '0.01');
  final _creditCtrl = TextEditingController(text: '0');
  final _txNoCtrl = TextEditingController(text: 'FSG/01/26070001');
  final _txDateCtrl = TextEditingController(text: '2026-07-16');
  final _descCtrl = TextEditingController(text: 'sample journal description');
  final _budgetTypeCtrl = TextEditingController(text: '0');

  bool _batchMode = false;
  bool _useFormData = false;
  String _status = 'Ready';
  String _resolvedPayloadJson = '';
  String? _errorMessage;

  @override
  void dispose() {
    _deptCtrl.dispose();
    _coaCtrl.dispose();
    _debitCtrl.dispose();
    _creditCtrl.dispose();
    _txNoCtrl.dispose();
    _txDateCtrl.dispose();
    _descCtrl.dispose();
    _budgetTypeCtrl.dispose();
    super.dispose();
  }

  Future<void> _executeWorkflow() async {
    setState(() {
      _status = 'Executing...';
      _errorMessage = null;
      _resolvedPayloadJson = '';
    });

    final captured = <HttpData>[];
    final executor = _ShowcaseHttpExecutor((req) async {
      captured.add(req);
      return HttpResult(
        status: 201,
        data: [
          {'status': 'created', 'count': req.bodyAsList.length}
        ],
      );
    });

    final workflowJson = _batchMode
        ? _buildBatchWorkflowJson()
        : _buildSingleArrayWorkflowJson();

    final formPayload = _batchMode
        ? <String, dynamic>{
            'transaction_no': _txNoCtrl.text,
            'transaction_date': _txDateCtrl.text,
            'rows': [
              {
                'department_id': _deptCtrl.text,
                'chart_of_account_id': _coaCtrl.text,
                'debit': _debitCtrl.text,
                'credit': _creditCtrl.text,
                'description': _descCtrl.text,
                'budget_type_id': _budgetTypeCtrl.text,
              },
              {
                'department_id': _deptCtrl.text,
                'chart_of_account_id': '10101',
                'debit': _creditCtrl.text,
                'credit': _debitCtrl.text,
                'description': 'Offset ${_descCtrl.text}',
                'budget_type_id': _budgetTypeCtrl.text,
              },
            ],
          }
        : <String, dynamic>{
            'department_id': _deptCtrl.text,
            'chart_of_account_id': _coaCtrl.text,
            'debit': _debitCtrl.text,
            'credit': _creditCtrl.text,
            'transaction_no': _txNoCtrl.text,
            'transaction_date': _txDateCtrl.text,
            'description': _descCtrl.text,
            'budget_type_id': _budgetTypeCtrl.text,
          };

    try {
      final definition = WorkflowDefinition.fromJson(workflowJson);
      final ctx = WorkflowContext(
        form: formPayload,
        vars: {'mock_token': 'demo_jwt_token'},
        auth: const AuthContext(permissions: []),
        httpExecutor: executor,
      );

      final result = await WorkflowExecutor(definition).run(ctx);
      if (!mounted) return;

      if (result.isSuccess && captured.isNotEmpty) {
        final req = captured.first;
        setState(() {
          _status = 'POST ${req.url} -> 201 Created (${req.bodyAsList.length} item)';
          _resolvedPayloadJson =
              const JsonEncoder.withIndent('  ').convert(req.body);
        });
      } else {
        setState(() {
          _status = 'Failed';
          _errorMessage = result.error?.message ?? 'Unknown workflow error';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = 'Failed';
        _errorMessage = e.toString();
      });
    }
  }

  Map<String, dynamic> _buildSingleArrayWorkflowJson() => {
        'type': 'workflow',
        'actions': [
          {
            'type': 'http',
            'name': 'create_journal',
            'http': {
              'method': 'POST',
              'url': 'https://api.example.com/transaction-journal-accountings',
              'headers': {
                'Authorization': 'Bearer {{ vars.mock_token }}',
                'Content-Type': 'application/json',
              },
              'body': [
                {
                  'department_id': '{{ form.department_id }}',
                  'chart_of_account_id': '{{ form.chart_of_account_id }}',
                  'debit': '{{ Number(form.debit || 0) }}',
                  'credit': '{{ Number(form.credit || 0) }}',
                  'transaction_no': '{{ form.transaction_no }}',
                  'transaction_date': '{{ form.transaction_date }}T00:00:00Z',
                  'unique': ' : {{ form.transaction_no }}',
                  'value': "{{ Number(form.debit || 0) > 0 ? 'D' : 'C' }}",
                  'description': '{{ form.description }}',
                  'trans': 'FS',
                  'tb': false,
                  'budget_type_id': '{{ Number(form.budget_type_id || 0) }}',
                  'release_date': null,
                },
              ],
              'use_form_data': _useFormData,
            },
          },
        ],
      };

  Map<String, dynamic> _buildBatchWorkflowJson() => {
        'type': 'workflow',
        'actions': [
          {'type': 'set_var', 'key': 'journal_payload', 'value': []},
          {
            'type': 'loop',
            'items': '{{ form.rows }}',
            'item_var': 'row',
            'actions': [
              {
                'type': 'append_var',
                'key': 'journal_payload',
                'value': {
                  'department_id': '{{ vars.row.department_id }}',
                  'chart_of_account_id': '{{ vars.row.chart_of_account_id }}',
                  'debit': '{{ Number(vars.row.debit || 0) }}',
                  'credit': '{{ Number(vars.row.credit || 0) }}',
                  'transaction_no': '{{ form.transaction_no }}',
                  'transaction_date': '{{ form.transaction_date }}T00:00:00Z',
                  'unique': ' : {{ form.transaction_no }}',
                  'value': "{{ Number(vars.row.debit || 0) > 0 ? 'D' : 'C' }}",
                  'description': '{{ vars.row.description }}',
                  'trans': 'FS',
                  'tb': false,
                  'budget_type_id':
                      '{{ Number(vars.row.budget_type_id || 0) }}',
                  'release_date': null,
                },
              },
            ],
          },
          {
            'type': 'http',
            'name': 'create_journal_batch',
            'http': {
              'method': 'POST',
              'url': 'https://api.example.com/transaction-journal-accountings',
              'headers': {
                'Authorization': 'Bearer {{ vars.mock_token }}',
                'Content-Type': 'application/json',
              },
              'body': '{{ vars.journal_payload }}',
              'use_form_data': _useFormData,
            },
          },
        ],
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HttpData JSON Array Body (Issue #21)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Dynamic Batch Mode (loop + append_var -> body: "{{ vars.journal_payload }}")',
                      ),
                      value: _batchMode,
                      onChanged: (v) => setState(() => _batchMode = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Simulate Invalid use_form_data: true (Fail-Fast Guard)',
                      ),
                      value: _useFormData,
                      onChanged: (v) => setState(() => _useFormData = v),
                    ),
                    const SizedBox(height: 8),
                    _buildField('Department ID', _deptCtrl),
                    _buildField('Chart of Account ID', _coaCtrl),
                    _buildField('Debit', _debitCtrl),
                    _buildField('Credit', _creditCtrl),
                    _buildField('Transaction No', _txNoCtrl),
                    _buildField('Transaction Date (YYYY-MM-DD)', _txDateCtrl),
                    _buildField('Description', _descCtrl),
                    _buildField('Budget Type ID', _budgetTypeCtrl),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _executeWorkflow,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Execute Workflow'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status: $_status',
                        style: TextStyle(
                          color: _errorMessage != null
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_errorMessage != null)
                        SelectableText(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.redAccent),
                        )
                      else
                        SelectableText(
                          _resolvedPayloadJson.isEmpty
                              ? 'Click "Execute Workflow" to inspect the resolved JSON Array body.'
                              : _resolvedPayloadJson,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

class _ShowcaseHttpExecutor implements HttpExecutor {
  final Future<HttpResult> Function(HttpData request) onExecute;

  _ShowcaseHttpExecutor(this.onExecute);

  @override
  Future<HttpResult> execute(HttpData request) => onExecute(request);
}

@UseCase(
  name: 'Array Request Body (Create Journal)',
  type: HttpDataArrayBodyShowcase,
  path: '[Network]',
)
Widget httpDataArrayBodyUseCase(BuildContext context) {
  return const HttpDataArrayBodyShowcase();
}
