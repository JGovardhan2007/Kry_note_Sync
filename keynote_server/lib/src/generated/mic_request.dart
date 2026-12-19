/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:serverpod/serverpod.dart' as _is;

abstract class MicRequest
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  MicRequest._({
    this.id,
    required this.roomId,
    required this.participantId,
    required this.nickname,
    this.topic,
    required this.status,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory MicRequest({
    int? id,
    required int roomId,
    required int participantId,
    required String nickname,
    String? topic,
    required String status,
    DateTime? createdAt,
  }) = _MicRequestImpl;

  factory MicRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return MicRequest(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      participantId: jsonSerialization['participantId'] as int,
      nickname: jsonSerialization['nickname'] as String,
      topic: jsonSerialization['topic'] as String?,
      status: jsonSerialization['status'] as String,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = MicRequestTable();

  static const db = MicRequestRepository._();

  @override
  int? id;

  int roomId;

  int participantId;

  String nickname;

  String? topic;

  String status;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [MicRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MicRequest copyWith({
    int? id,
    int? roomId,
    int? participantId,
    String? nickname,
    String? topic,
    String? status,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MicRequest',
      if (id != null) 'id': id,
      'roomId': roomId,
      'participantId': participantId,
      'nickname': nickname,
      if (topic != null) 'topic': topic,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MicRequest',
      if (id != null) 'id': id,
      'roomId': roomId,
      'participantId': participantId,
      'nickname': nickname,
      if (topic != null) 'topic': topic,
      'status': status,
      'createdAt': createdAt.toJson(),
    };
  }

  static MicRequestInclude include() {
    return MicRequestInclude._();
  }

  static MicRequestIncludeList includeList({
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    MicRequestInclude? include,
  }) {
    return MicRequestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MicRequestImpl extends MicRequest {
  _MicRequestImpl({
    int? id,
    required int roomId,
    required int participantId,
    required String nickname,
    String? topic,
    required String status,
    DateTime? createdAt,
  }) : super._(
         id: id,
         roomId: roomId,
         participantId: participantId,
         nickname: nickname,
         topic: topic,
         status: status,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [MicRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  MicRequest copyWith({
    Object? id = _Undefined,
    int? roomId,
    int? participantId,
    String? nickname,
    Object? topic = _Undefined,
    String? status,
    DateTime? createdAt,
  }) {
    return MicRequest(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      participantId: participantId ?? this.participantId,
      nickname: nickname ?? this.nickname,
      topic: topic is String? ? topic : this.topic,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class MicRequestUpdateTable extends _is.UpdateTable<MicRequestTable> {
  MicRequestUpdateTable(super.table);

  _is.ColumnValue<int, int> roomId(int value) => _is.ColumnValue(
    table.roomId,
    value,
  );

  _is.ColumnValue<int, int> participantId(int value) => _is.ColumnValue(
    table.participantId,
    value,
  );

  _is.ColumnValue<String, String> nickname(String value) => _is.ColumnValue(
    table.nickname,
    value,
  );

  _is.ColumnValue<String, String> topic(String? value) => _is.ColumnValue(
    table.topic,
    value,
  );

  _is.ColumnValue<String, String> status(String value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class MicRequestTable extends _is.Table<int?> {
  MicRequestTable({super.tableRelation}) : super(tableName: 'mic_requests') {
    updateTable = MicRequestUpdateTable(this);
    roomId = _is.ColumnInt(
      'roomId',
      this,
    );
    participantId = _is.ColumnInt(
      'participantId',
      this,
    );
    nickname = _is.ColumnString(
      'nickname',
      this,
    );
    topic = _is.ColumnString(
      'topic',
      this,
    );
    status = _is.ColumnString(
      'status',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
  }

  late final MicRequestUpdateTable updateTable;

  late final _is.ColumnInt roomId;

  late final _is.ColumnInt participantId;

  late final _is.ColumnString nickname;

  late final _is.ColumnString topic;

  late final _is.ColumnString status;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    roomId,
    participantId,
    nickname,
    topic,
    status,
    createdAt,
  ];
}

class MicRequestInclude extends _is.IncludeObject {
  MicRequestInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => MicRequest.t;
}

class MicRequestIncludeList extends _is.IncludeList {
  MicRequestIncludeList._({
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MicRequest.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => MicRequest.t;
}

class MicRequestRepository {
  const MicRequestRepository._();

  /// Returns a list of [MicRequest]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<MicRequest>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MicRequest>(
      where: where?.call(MicRequest.t),
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MicRequest]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `MicRequest.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<MicRequest>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MicRequest>(
      where: where?.call(MicRequest.t),
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MicRequest] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<MicRequest?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    int? offset,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MicRequest>(
      where: where?.call(MicRequest.t),
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MicRequest] by its [id] or null if no such row exists.
  Future<MicRequest?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MicRequest>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MicRequest]s in the list and returns the inserted rows.
  ///
  /// The returned [MicRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> insert(
    _is.DatabaseSession session,
    List<MicRequest> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MicRequest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MicRequest] and returns the inserted row.
  ///
  /// The returned [MicRequest] will have its `id` field set.
  Future<MicRequest> insertRow(
    _is.DatabaseSession session,
    MicRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<MicRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MicRequest]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [MicRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> upsert(
    _is.DatabaseSession session,
    List<MicRequest> rows, {
    required _is.ColumnSelections<MicRequestTable> conflictColumns,
    _is.ColumnSelections<MicRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<MicRequestTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MicRequest>(
      rows,
      conflictColumns: conflictColumns(MicRequest.t),
      updateColumns: updateColumns?.call(MicRequest.t),
      updateWhere: updateWhere?.call(MicRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MicRequest] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [MicRequest] will have its `id` field set.
  Future<MicRequest?> upsertRow(
    _is.DatabaseSession session,
    MicRequest row, {
    required _is.ColumnSelections<MicRequestTable> conflictColumns,
    _is.ColumnSelections<MicRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<MicRequestTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MicRequest>(
      row,
      conflictColumns: conflictColumns(MicRequest.t),
      updateColumns: updateColumns?.call(MicRequest.t),
      updateWhere: updateWhere?.call(MicRequest.t),
      transaction: transaction,
    );
  }

  /// Updates all [MicRequest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> update(
    _is.DatabaseSession session,
    List<MicRequest> rows, {
    _is.ColumnSelections<MicRequestTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MicRequest>(
      rows,
      columns: columns?.call(MicRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MicRequest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MicRequest> updateRow(
    _is.DatabaseSession session,
    MicRequest row, {
    _is.ColumnSelections<MicRequestTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<MicRequest>(
      row,
      columns: columns?.call(MicRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MicRequest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MicRequest?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<MicRequestUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<MicRequest>(
      id,
      columnValues: columnValues(MicRequest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MicRequest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MicRequestUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MicRequestTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MicRequest>(
      columnValues: columnValues(MicRequest.t.updateTable),
      where: where(MicRequest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MicRequest]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> delete(
    _is.DatabaseSession session,
    List<MicRequest> rows, {
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MicRequest>(
      rows,
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MicRequest].
  Future<MicRequest> deleteRow(
    _is.DatabaseSession session,
    MicRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MicRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MicRequest>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MicRequestTable> where,
    _is.OrderByBuilder<MicRequestTable>? orderBy,
    _is.OrderByListBuilder<MicRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MicRequest>(
      where: where(MicRequest.t),
      orderBy: orderBy?.call(MicRequest.t),
      orderByList: orderByList?.call(MicRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MicRequestTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MicRequest>(
      where: where?.call(MicRequest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MicRequest] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MicRequestTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MicRequest>(
      where: where(MicRequest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
