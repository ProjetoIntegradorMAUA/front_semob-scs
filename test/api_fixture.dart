import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:navbar/services/api_semob.dart';

ApiSemob apiFixture({
  FutureOr<http.Response?> Function(http.Request)? responder,
}) => ApiSemob(
  url: 'http://localhost:8000/api/v1',
  client: MockClient((request) async {
    final resposta = await responder?.call(request);
    if (resposta != null) return resposta;
    final path = request.url.path.replaceFirst('/api/v1', '');
    final body = switch (path) {
      '/dashboard/data-coverage' => {
        'operations': _coverage,
        'passengers': _coverage,
        'financials': _coverage,
        'hourly_operations': _coverage,
      },
      '/dashboard/overview' => {
        'totals': {'total_km': 720.0},
        'daily': [
          {
            'date': '2026-08-01',
            'scheduled_trips': 100,
            'completed_trips': 98,
            'sales': 1000.0,
            'usage': 750.0,
          },
        ],
        'top_lines': [_line],
      },
      '/analytics/operations' => {
        'totals': {'total_km': 720.0},
        'daily': [
          {'date': '2026-08-01', 'scheduled': 100, 'completed': 98},
        ],
        'lines': [_line],
        'time_bands': [
          {'label': 'Manhã', 'scheduled': 50, 'completed': 49},
        ],
      },
      '/analytics/passengers' => {
        'daily': [
          {
            'date': '2026-08-01',
            'fare_gate': 10,
            'prepaid': 5,
            'non_paying': 2,
          },
        ],
        'hourly_supply': [
          {'hour': 4, 'trips': 12},
        ],
      },
      '/analytics/financials' => {
        'daily': [
          {'date': '2026-08-01', 'sales': 1000.0, 'usage': 750.0},
        ],
        'weekly': [
          {'week': 1, 'passengers': 17},
        ],
        'monthly': [
          {'year': 2026, 'month': 8, 'sales': 1000.0},
        ],
      },
      '/alerts' => {
        'items': [
          {
            'id': 'a1',
            'date': '2026-08-01',
            'line_code': '01',
            'type': 'Viagens',
            'description': 'Viagens não realizadas',
            'severity': 'critical',
            'status': 'open',
          },
        ],
        'meta': {'total': 1},
      },
      '/auth/me' => {'nome': 'Gestor SEMOB'},
      '/preferences/me' => {'theme': 'light'},
      '/reports' =>
        request.method == 'POST'
            ? {
                'id': 'r1',
                'status': 'completed',
                'file_name': 'relatorio.csv',
                'content_type': 'text/csv',
              }
            : {
                'items': [],
                'meta': {'total': 0},
              },
      _ => throw StateError('Rota não prevista no teste: $path'),
    };
    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      request.method == 'POST' ? 201 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }),
);

const _coverage = {
  'records': 1,
  'start_date': '2026-08-01',
  'end_date': '2026-08-31',
};

const _line = {'line_code': '01', 'total_km': 720.0, 'completed_trips': 98};
