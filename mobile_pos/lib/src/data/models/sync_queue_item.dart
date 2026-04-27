class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.entity,
    required this.operation,
    required this.payload,
    required this.createdAt,
  });

  final String id;
  final String entity;
  final String operation;
  final String payload;
  final String createdAt;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'entity': entity,
      'operation': operation,
      'payload': payload,
      'created_at': createdAt,
    };
  }
}
