import 'package:equatable/equatable.dart';

enum JobStatus { open, inProgress, completed, cancelled, expired }
enum ServiceCategory {
  plumber, electrician, carpenter, painter, hvacTechnician, generalHandyman;

  String get displayName => switch (this) {
    plumber        => 'Plumber',
    electrician    => 'Electrician',
    carpenter      => 'Carpenter',
    painter        => 'Painter',
    hvacTechnician => 'HVAC Technician',
    generalHandyman => 'General Handyman',
  };

  String get apiValue => switch (this) {
    plumber        => 'PLUMBER',
    electrician    => 'ELECTRICIAN',
    carpenter      => 'CARPENTER',
    painter        => 'PAINTER',
    hvacTechnician => 'HVAC_TECHNICIAN',
    generalHandyman => 'GENERAL_HANDYMAN',
  };

  static ServiceCategory fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'PLUMBER'          => plumber,
      'ELECTRICIAN'      => electrician,
      'CARPENTER'        => carpenter,
      'PAINTER'          => painter,
      'HVAC_TECHNICIAN'  => hvacTechnician,
      'GENERAL_HANDYMAN' => generalHandyman,
      _                  => generalHandyman, // safe fallback for unknown values
    };
  }
}

class BidModel extends Equatable {
  const BidModel({
    required this.bidId,
    required this.jobId,
    required this.workerId,
    required this.workerName,
    required this.workerProfession,
    required this.amount,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String  bidId;
  final String  jobId;
  final String  workerId;
  final String  workerName;
  final String? workerProfession;
  final double  amount;
  final String? message;
  final String  status;
  final DateTime createdAt;

  bool get isPending  => status == 'PENDING';
  bool get isAccepted => status == 'ACCEPTED';

  factory BidModel.fromJson(Map<String, dynamic> j) => BidModel(
    bidId:            j['bidId']            as String,
    jobId:            j['jobId']            as String,
    workerId:         j['workerId']         as String,
    workerName:       j['workerName']       as String,
    workerProfession: j['workerProfession'] as String?,
    amount:           (j['amount'] as num).toDouble(),
    message:          j['message']          as String?,
    status:           j['status']           as String,
    createdAt:        DateTime.parse(j['createdAt'] as String),
  );

  @override
  List<Object?> get props => [bidId];
}

class JobModel extends Equatable {
  const JobModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.category,
    required this.description,
    required this.longitude,
    required this.latitude,
    required this.addressLabel,
    required this.proposedPrice,
    required this.status,
    required this.bidCount,
    required this.createdAt,
    required this.expiresAt,
    this.bids = const [],
  });

  final String          id;
  final String          clientId;
  final String          clientName;
  final ServiceCategory category;
  final String          description;
  final double          longitude;
  final double          latitude;
  final String?         addressLabel;
  final double          proposedPrice;
  final JobStatus       status;
  final int             bidCount;
  final DateTime        createdAt;
  final DateTime?       expiresAt;
  final List<BidModel>  bids;

  bool get isOpen       => status == JobStatus.open;
  bool get isInProgress => status == JobStatus.inProgress;

  factory JobModel.fromJson(Map<String, dynamic> j) {
    final rawStatus = j['status'] as String? ?? 'OPEN';
    final status = switch (rawStatus.toUpperCase()) {
      'IN_PROGRESS' => JobStatus.inProgress,
      'COMPLETED'   => JobStatus.completed,
      'CANCELLED'   => JobStatus.cancelled,
      'EXPIRED'     => JobStatus.expired,
      _             => JobStatus.open,
    };
    return JobModel(
      id:            j['id']            as String,
      clientId:      j['clientId']      as String,
      clientName:    j['clientName']    as String,
      category:      ServiceCategory.fromApi(j['category'] as String? ?? 'OTHER'),
      description:   j['description']  as String,
      longitude:     (j['longitude']   as num).toDouble(),
      latitude:      (j['latitude']    as num).toDouble(),
      addressLabel:  j['addressLabel'] as String?,
      proposedPrice: (j['proposedPrice'] as num).toDouble(),
      status:        status,
      bidCount:      j['bidCount']     as int? ?? 0,
      createdAt:     DateTime.parse(j['createdAt'] as String),
      expiresAt:     j['expiresAt'] != null
                       ? DateTime.parse(j['expiresAt'] as String) : null,
      bids:          (j['bids'] as List<dynamic>? ?? [])
                       .map((b) => BidModel.fromJson(b as Map<String, dynamic>))
                       .toList(),
    );
  }

  @override
  List<Object?> get props => [id];
}
