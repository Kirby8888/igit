class TreatmentRecord {
  const TreatmentRecord({
    required this.id,
    required this.treatmentDate,
    required this.procedure,
    required this.status,
    required this.fee,
    this.diagnosis,
    this.notes,
    this.dentist,
    this.toothNumbers = const [],
  });

  final int id;
  final String treatmentDate;
  final String? procedure;
  final String status;
  final double fee;
  final String? diagnosis;
  final String? notes;
  final String? dentist;
  final List<String> toothNumbers;

  factory TreatmentRecord.fromJson(Map<String, dynamic> json) {
    return TreatmentRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      treatmentDate: json['treatment_date'] as String? ?? '',
      procedure: json['procedure'] as String?,
      status: json['status'] as String? ?? '',
      fee: (json['fee'] as num? ?? 0).toDouble(),
      diagnosis: json['diagnosis'] as String?,
      notes: json['notes'] as String?,
      dentist: json['dentist'] as String?,
      toothNumbers: (json['tooth_numbers'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class InvoiceRecord {
  const InvoiceRecord({
    required this.id,
    required this.invoiceNo,
    required this.invoiceDate,
    required this.status,
    required this.total,
    required this.balance,
    required this.amountPaid,
    this.clinic,
  });

  final int id;
  final String invoiceNo;
  final String invoiceDate;
  final String status;
  final double total;
  final double balance;
  final double amountPaid;
  final String? clinic;

  factory InvoiceRecord.fromJson(Map<String, dynamic> json) {
    return InvoiceRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      invoiceNo: json['invoice_no'] as String? ?? '',
      invoiceDate: json['invoice_date'] as String? ?? '',
      status: json['status'] as String? ?? '',
      total: (json['total'] as num? ?? 0).toDouble(),
      balance: (json['balance'] as num? ?? 0).toDouble(),
      amountPaid: (json['amount_paid'] as num? ?? 0).toDouble(),
      clinic: json['clinic'] as String?,
    );
  }
}
