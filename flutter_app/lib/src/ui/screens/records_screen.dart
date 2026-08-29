import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../services/api_client.dart';
import '../../services/auth_store.dart';
import '../../services/patient_api_service.dart';
import '../widgets/section_card.dart';
import '../widgets/status_chip.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late Future<LoadResult<RecordsData>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadRecords();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadRecords();
    });
    try {
      await _future;
    } catch (_) {}
  }

  Future<LoadResult<RecordsData>> _loadRecords() {
    final token = widget.authStore.token;
    if (token == null || token.isEmpty) {
      return Future.error(
          ApiException('Your session expired. Please log in again.'));
    }

    return widget.authStore.api.fetchRecords(token);
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_PH', symbol: 'PHP ');

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<LoadResult<RecordsData>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final message = snapshot.error is ApiException
                  ? (snapshot.error as ApiException).message
                  : 'Unable to load records.';

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [Text(message)],
              );
            }

            final result = snapshot.data;
            final records = result?.data;
            if (records == null) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [Center(child: Text('No records found.'))],
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (result?.isFromCache ?? false) ...[
                  const _OfflineNotice(
                    message:
                        'Showing the last synced treatment and invoice records.',
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.navy, AppTheme.navy2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Treatment history and invoice details stay synced with your portal records.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.fade(Colors.white, 0.82),
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Treatments',
                  child: Column(
                    children: records.treatments.isEmpty
                        ? const [Text('No treatment records yet.')]
                        : records.treatments
                            .map(
                              (record) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(record.procedure ?? 'Treatment'),
                                subtitle: Text(
                                    '${record.treatmentDate} - ${record.dentist ?? 'Assigned dentist'}'),
                                trailing: StatusChip(record.status),
                              ),
                            )
                            .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Invoices',
                  child: Column(
                    children: records.invoices.isEmpty
                        ? const [Text('No invoices yet.')]
                        : records.invoices
                            .map(
                              (invoice) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(invoice.invoiceNo),
                                subtitle: Text(
                                  '${invoice.invoiceDate} - ${currency.format(invoice.total)} total\nBalance: ${currency.format(invoice.balance)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                ),
                                trailing: StatusChip(invoice.status),
                              ),
                            )
                            .toList(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
