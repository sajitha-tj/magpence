// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openingBalanceMeta = const VerificationMeta(
    'openingBalance',
  );
  @override
  late final GeneratedColumn<int> openingBalance = GeneratedColumn<int>(
    'opening_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _separateMeta = const VerificationMeta(
    'separate',
  );
  @override
  late final GeneratedColumn<bool> separate = GeneratedColumn<bool>(
    'separate',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("separate" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _earnsInterestMeta = const VerificationMeta(
    'earnsInterest',
  );
  @override
  late final GeneratedColumn<bool> earnsInterest = GeneratedColumn<bool>(
    'earns_interest',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("earns_interest" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _interestRateMeta = const VerificationMeta(
    'interestRate',
  );
  @override
  late final GeneratedColumn<int> interestRate = GeneratedColumn<int>(
    'interest_rate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interestTaxMeta = const VerificationMeta(
    'interestTax',
  );
  @override
  late final GeneratedColumn<int> interestTax = GeneratedColumn<int>(
    'interest_tax',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _interestMonthsMeta = const VerificationMeta(
    'interestMonths',
  );
  @override
  late final GeneratedColumn<int> interestMonths = GeneratedColumn<int>(
    'interest_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _interestDayMeta = const VerificationMeta(
    'interestDay',
  );
  @override
  late final GeneratedColumn<int> interestDay = GeneratedColumn<int>(
    'interest_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interestMonthMeta = const VerificationMeta(
    'interestMonth',
  );
  @override
  late final GeneratedColumn<int> interestMonth = GeneratedColumn<int>(
    'interest_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(12),
  );
  static const VerificationMeta _interestLowestMeta = const VerificationMeta(
    'interestLowest',
  );
  @override
  late final GeneratedColumn<bool> interestLowest = GeneratedColumn<bool>(
    'interest_lowest',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("interest_lowest" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _interestSinceMeta = const VerificationMeta(
    'interestSince',
  );
  @override
  late final GeneratedColumn<String> interestSince = GeneratedColumn<String>(
    'interest_since',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interestUntilMeta = const VerificationMeta(
    'interestUntil',
  );
  @override
  late final GeneratedColumn<String> interestUntil = GeneratedColumn<String>(
    'interest_until',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _depositStartMeta = const VerificationMeta(
    'depositStart',
  );
  @override
  late final GeneratedColumn<String> depositStart = GeneratedColumn<String>(
    'deposit_start',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _depositEndMeta = const VerificationMeta(
    'depositEnd',
  );
  @override
  late final GeneratedColumn<String> depositEnd = GeneratedColumn<String>(
    'deposit_end',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _interestBeforeMeta = const VerificationMeta(
    'interestBefore',
  );
  @override
  late final GeneratedColumn<String> interestBefore = GeneratedColumn<String>(
    'interest_before',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    openingBalance,
    position,
    archived,
    updatedAt,
    currency,
    separate,
    earnsInterest,
    interestRate,
    interestTax,
    interestMonths,
    interestDay,
    interestMonth,
    interestLowest,
    interestSince,
    interestUntil,
    depositStart,
    depositEnd,
    interestBefore,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('opening_balance')) {
      context.handle(
        _openingBalanceMeta,
        openingBalance.isAcceptableOrUnknown(
          data['opening_balance']!,
          _openingBalanceMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('separate')) {
      context.handle(
        _separateMeta,
        separate.isAcceptableOrUnknown(data['separate']!, _separateMeta),
      );
    }
    if (data.containsKey('earns_interest')) {
      context.handle(
        _earnsInterestMeta,
        earnsInterest.isAcceptableOrUnknown(
          data['earns_interest']!,
          _earnsInterestMeta,
        ),
      );
    }
    if (data.containsKey('interest_rate')) {
      context.handle(
        _interestRateMeta,
        interestRate.isAcceptableOrUnknown(
          data['interest_rate']!,
          _interestRateMeta,
        ),
      );
    }
    if (data.containsKey('interest_tax')) {
      context.handle(
        _interestTaxMeta,
        interestTax.isAcceptableOrUnknown(
          data['interest_tax']!,
          _interestTaxMeta,
        ),
      );
    }
    if (data.containsKey('interest_months')) {
      context.handle(
        _interestMonthsMeta,
        interestMonths.isAcceptableOrUnknown(
          data['interest_months']!,
          _interestMonthsMeta,
        ),
      );
    }
    if (data.containsKey('interest_day')) {
      context.handle(
        _interestDayMeta,
        interestDay.isAcceptableOrUnknown(
          data['interest_day']!,
          _interestDayMeta,
        ),
      );
    }
    if (data.containsKey('interest_month')) {
      context.handle(
        _interestMonthMeta,
        interestMonth.isAcceptableOrUnknown(
          data['interest_month']!,
          _interestMonthMeta,
        ),
      );
    }
    if (data.containsKey('interest_lowest')) {
      context.handle(
        _interestLowestMeta,
        interestLowest.isAcceptableOrUnknown(
          data['interest_lowest']!,
          _interestLowestMeta,
        ),
      );
    }
    if (data.containsKey('interest_since')) {
      context.handle(
        _interestSinceMeta,
        interestSince.isAcceptableOrUnknown(
          data['interest_since']!,
          _interestSinceMeta,
        ),
      );
    }
    if (data.containsKey('interest_until')) {
      context.handle(
        _interestUntilMeta,
        interestUntil.isAcceptableOrUnknown(
          data['interest_until']!,
          _interestUntilMeta,
        ),
      );
    }
    if (data.containsKey('deposit_start')) {
      context.handle(
        _depositStartMeta,
        depositStart.isAcceptableOrUnknown(
          data['deposit_start']!,
          _depositStartMeta,
        ),
      );
    }
    if (data.containsKey('deposit_end')) {
      context.handle(
        _depositEndMeta,
        depositEnd.isAcceptableOrUnknown(data['deposit_end']!, _depositEndMeta),
      );
    }
    if (data.containsKey('interest_before')) {
      context.handle(
        _interestBeforeMeta,
        interestBefore.isAcceptableOrUnknown(
          data['interest_before']!,
          _interestBeforeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      openingBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      separate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}separate'],
      )!,
      earnsInterest: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}earns_interest'],
      )!,
      interestRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_rate'],
      ),
      interestTax: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_tax'],
      )!,
      interestMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_months'],
      )!,
      interestDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_day'],
      ),
      interestMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_month'],
      )!,
      interestLowest: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}interest_lowest'],
      )!,
      interestSince: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interest_since'],
      ),
      interestUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interest_until'],
      ),
      depositStart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deposit_start'],
      ),
      depositEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deposit_end'],
      ),
      interestBefore: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interest_before'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String name;
  final String icon;
  final int openingBalance;
  final int position;
  final bool archived;
  final DateTime updatedAt;

  /// The code of its currency, or null for the one of the app. Added in
  /// version 4.
  final String? currency;

  /// Kept out of totals, budgets and Analytics. One in another currency always
  /// is. Added in version 4.
  final bool separate;

  /// Whether it earns interest. What follows stays when this is turned off. All
  /// of it is explained at [Interest], and was added in version 7.
  final bool earnsInterest;
  final int? interestRate;
  final int interestTax;
  final int interestMonths;
  final int? interestDay;
  final int interestMonth;
  final bool interestLowest;

  /// Days, as `2026-12-28`.
  final String? interestSince;
  final String? interestUntil;

  /// The days on which a fixed deposit starts and matures, both or neither. See
  /// [Interest.term]. Added in version 8.
  final String? depositStart;
  final String? depositEnd;

  /// How interest was before that, see [Interest.earlierText]. Added in version
  /// 8.
  final String? interestBefore;
  const AccountRow({
    required this.id,
    required this.name,
    required this.icon,
    required this.openingBalance,
    required this.position,
    required this.archived,
    required this.updatedAt,
    this.currency,
    required this.separate,
    required this.earnsInterest,
    this.interestRate,
    required this.interestTax,
    required this.interestMonths,
    this.interestDay,
    required this.interestMonth,
    required this.interestLowest,
    this.interestSince,
    this.interestUntil,
    this.depositStart,
    this.depositEnd,
    this.interestBefore,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['opening_balance'] = Variable<int>(openingBalance);
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['separate'] = Variable<bool>(separate);
    map['earns_interest'] = Variable<bool>(earnsInterest);
    if (!nullToAbsent || interestRate != null) {
      map['interest_rate'] = Variable<int>(interestRate);
    }
    map['interest_tax'] = Variable<int>(interestTax);
    map['interest_months'] = Variable<int>(interestMonths);
    if (!nullToAbsent || interestDay != null) {
      map['interest_day'] = Variable<int>(interestDay);
    }
    map['interest_month'] = Variable<int>(interestMonth);
    map['interest_lowest'] = Variable<bool>(interestLowest);
    if (!nullToAbsent || interestSince != null) {
      map['interest_since'] = Variable<String>(interestSince);
    }
    if (!nullToAbsent || interestUntil != null) {
      map['interest_until'] = Variable<String>(interestUntil);
    }
    if (!nullToAbsent || depositStart != null) {
      map['deposit_start'] = Variable<String>(depositStart);
    }
    if (!nullToAbsent || depositEnd != null) {
      map['deposit_end'] = Variable<String>(depositEnd);
    }
    if (!nullToAbsent || interestBefore != null) {
      map['interest_before'] = Variable<String>(interestBefore);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      openingBalance: Value(openingBalance),
      position: Value(position),
      archived: Value(archived),
      updatedAt: Value(updatedAt),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      separate: Value(separate),
      earnsInterest: Value(earnsInterest),
      interestRate: interestRate == null && nullToAbsent
          ? const Value.absent()
          : Value(interestRate),
      interestTax: Value(interestTax),
      interestMonths: Value(interestMonths),
      interestDay: interestDay == null && nullToAbsent
          ? const Value.absent()
          : Value(interestDay),
      interestMonth: Value(interestMonth),
      interestLowest: Value(interestLowest),
      interestSince: interestSince == null && nullToAbsent
          ? const Value.absent()
          : Value(interestSince),
      interestUntil: interestUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(interestUntil),
      depositStart: depositStart == null && nullToAbsent
          ? const Value.absent()
          : Value(depositStart),
      depositEnd: depositEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(depositEnd),
      interestBefore: interestBefore == null && nullToAbsent
          ? const Value.absent()
          : Value(interestBefore),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      openingBalance: serializer.fromJson<int>(json['openingBalance']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      currency: serializer.fromJson<String?>(json['currency']),
      separate: serializer.fromJson<bool>(json['separate']),
      earnsInterest: serializer.fromJson<bool>(json['earnsInterest']),
      interestRate: serializer.fromJson<int?>(json['interestRate']),
      interestTax: serializer.fromJson<int>(json['interestTax']),
      interestMonths: serializer.fromJson<int>(json['interestMonths']),
      interestDay: serializer.fromJson<int?>(json['interestDay']),
      interestMonth: serializer.fromJson<int>(json['interestMonth']),
      interestLowest: serializer.fromJson<bool>(json['interestLowest']),
      interestSince: serializer.fromJson<String?>(json['interestSince']),
      interestUntil: serializer.fromJson<String?>(json['interestUntil']),
      depositStart: serializer.fromJson<String?>(json['depositStart']),
      depositEnd: serializer.fromJson<String?>(json['depositEnd']),
      interestBefore: serializer.fromJson<String?>(json['interestBefore']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'openingBalance': serializer.toJson<int>(openingBalance),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'currency': serializer.toJson<String?>(currency),
      'separate': serializer.toJson<bool>(separate),
      'earnsInterest': serializer.toJson<bool>(earnsInterest),
      'interestRate': serializer.toJson<int?>(interestRate),
      'interestTax': serializer.toJson<int>(interestTax),
      'interestMonths': serializer.toJson<int>(interestMonths),
      'interestDay': serializer.toJson<int?>(interestDay),
      'interestMonth': serializer.toJson<int>(interestMonth),
      'interestLowest': serializer.toJson<bool>(interestLowest),
      'interestSince': serializer.toJson<String?>(interestSince),
      'interestUntil': serializer.toJson<String?>(interestUntil),
      'depositStart': serializer.toJson<String?>(depositStart),
      'depositEnd': serializer.toJson<String?>(depositEnd),
      'interestBefore': serializer.toJson<String?>(interestBefore),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    String? icon,
    int? openingBalance,
    int? position,
    bool? archived,
    DateTime? updatedAt,
    Value<String?> currency = const Value.absent(),
    bool? separate,
    bool? earnsInterest,
    Value<int?> interestRate = const Value.absent(),
    int? interestTax,
    int? interestMonths,
    Value<int?> interestDay = const Value.absent(),
    int? interestMonth,
    bool? interestLowest,
    Value<String?> interestSince = const Value.absent(),
    Value<String?> interestUntil = const Value.absent(),
    Value<String?> depositStart = const Value.absent(),
    Value<String?> depositEnd = const Value.absent(),
    Value<String?> interestBefore = const Value.absent(),
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    openingBalance: openingBalance ?? this.openingBalance,
    position: position ?? this.position,
    archived: archived ?? this.archived,
    updatedAt: updatedAt ?? this.updatedAt,
    currency: currency.present ? currency.value : this.currency,
    separate: separate ?? this.separate,
    earnsInterest: earnsInterest ?? this.earnsInterest,
    interestRate: interestRate.present ? interestRate.value : this.interestRate,
    interestTax: interestTax ?? this.interestTax,
    interestMonths: interestMonths ?? this.interestMonths,
    interestDay: interestDay.present ? interestDay.value : this.interestDay,
    interestMonth: interestMonth ?? this.interestMonth,
    interestLowest: interestLowest ?? this.interestLowest,
    interestSince: interestSince.present
        ? interestSince.value
        : this.interestSince,
    interestUntil: interestUntil.present
        ? interestUntil.value
        : this.interestUntil,
    depositStart: depositStart.present ? depositStart.value : this.depositStart,
    depositEnd: depositEnd.present ? depositEnd.value : this.depositEnd,
    interestBefore: interestBefore.present
        ? interestBefore.value
        : this.interestBefore,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      openingBalance: data.openingBalance.present
          ? data.openingBalance.value
          : this.openingBalance,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      currency: data.currency.present ? data.currency.value : this.currency,
      separate: data.separate.present ? data.separate.value : this.separate,
      earnsInterest: data.earnsInterest.present
          ? data.earnsInterest.value
          : this.earnsInterest,
      interestRate: data.interestRate.present
          ? data.interestRate.value
          : this.interestRate,
      interestTax: data.interestTax.present
          ? data.interestTax.value
          : this.interestTax,
      interestMonths: data.interestMonths.present
          ? data.interestMonths.value
          : this.interestMonths,
      interestDay: data.interestDay.present
          ? data.interestDay.value
          : this.interestDay,
      interestMonth: data.interestMonth.present
          ? data.interestMonth.value
          : this.interestMonth,
      interestLowest: data.interestLowest.present
          ? data.interestLowest.value
          : this.interestLowest,
      interestSince: data.interestSince.present
          ? data.interestSince.value
          : this.interestSince,
      interestUntil: data.interestUntil.present
          ? data.interestUntil.value
          : this.interestUntil,
      depositStart: data.depositStart.present
          ? data.depositStart.value
          : this.depositStart,
      depositEnd: data.depositEnd.present
          ? data.depositEnd.value
          : this.depositEnd,
      interestBefore: data.interestBefore.present
          ? data.interestBefore.value
          : this.interestBefore,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('currency: $currency, ')
          ..write('separate: $separate, ')
          ..write('earnsInterest: $earnsInterest, ')
          ..write('interestRate: $interestRate, ')
          ..write('interestTax: $interestTax, ')
          ..write('interestMonths: $interestMonths, ')
          ..write('interestDay: $interestDay, ')
          ..write('interestMonth: $interestMonth, ')
          ..write('interestLowest: $interestLowest, ')
          ..write('interestSince: $interestSince, ')
          ..write('interestUntil: $interestUntil, ')
          ..write('depositStart: $depositStart, ')
          ..write('depositEnd: $depositEnd, ')
          ..write('interestBefore: $interestBefore')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    icon,
    openingBalance,
    position,
    archived,
    updatedAt,
    currency,
    separate,
    earnsInterest,
    interestRate,
    interestTax,
    interestMonths,
    interestDay,
    interestMonth,
    interestLowest,
    interestSince,
    interestUntil,
    depositStart,
    depositEnd,
    interestBefore,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.openingBalance == this.openingBalance &&
          other.position == this.position &&
          other.archived == this.archived &&
          other.updatedAt == this.updatedAt &&
          other.currency == this.currency &&
          other.separate == this.separate &&
          other.earnsInterest == this.earnsInterest &&
          other.interestRate == this.interestRate &&
          other.interestTax == this.interestTax &&
          other.interestMonths == this.interestMonths &&
          other.interestDay == this.interestDay &&
          other.interestMonth == this.interestMonth &&
          other.interestLowest == this.interestLowest &&
          other.interestSince == this.interestSince &&
          other.interestUntil == this.interestUntil &&
          other.depositStart == this.depositStart &&
          other.depositEnd == this.depositEnd &&
          other.interestBefore == this.interestBefore);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<int> openingBalance;
  final Value<int> position;
  final Value<bool> archived;
  final Value<DateTime> updatedAt;
  final Value<String?> currency;
  final Value<bool> separate;
  final Value<bool> earnsInterest;
  final Value<int?> interestRate;
  final Value<int> interestTax;
  final Value<int> interestMonths;
  final Value<int?> interestDay;
  final Value<int> interestMonth;
  final Value<bool> interestLowest;
  final Value<String?> interestSince;
  final Value<String?> interestUntil;
  final Value<String?> depositStart;
  final Value<String?> depositEnd;
  final Value<String?> interestBefore;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.currency = const Value.absent(),
    this.separate = const Value.absent(),
    this.earnsInterest = const Value.absent(),
    this.interestRate = const Value.absent(),
    this.interestTax = const Value.absent(),
    this.interestMonths = const Value.absent(),
    this.interestDay = const Value.absent(),
    this.interestMonth = const Value.absent(),
    this.interestLowest = const Value.absent(),
    this.interestSince = const Value.absent(),
    this.interestUntil = const Value.absent(),
    this.depositStart = const Value.absent(),
    this.depositEnd = const Value.absent(),
    this.interestBefore = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required String icon,
    this.openingBalance = const Value.absent(),
    required int position,
    this.archived = const Value.absent(),
    required DateTime updatedAt,
    this.currency = const Value.absent(),
    this.separate = const Value.absent(),
    this.earnsInterest = const Value.absent(),
    this.interestRate = const Value.absent(),
    this.interestTax = const Value.absent(),
    this.interestMonths = const Value.absent(),
    this.interestDay = const Value.absent(),
    this.interestMonth = const Value.absent(),
    this.interestLowest = const Value.absent(),
    this.interestSince = const Value.absent(),
    this.interestUntil = const Value.absent(),
    this.depositStart = const Value.absent(),
    this.depositEnd = const Value.absent(),
    this.interestBefore = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       icon = Value(icon),
       position = Value(position),
       updatedAt = Value(updatedAt);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? openingBalance,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<DateTime>? updatedAt,
    Expression<String>? currency,
    Expression<bool>? separate,
    Expression<bool>? earnsInterest,
    Expression<int>? interestRate,
    Expression<int>? interestTax,
    Expression<int>? interestMonths,
    Expression<int>? interestDay,
    Expression<int>? interestMonth,
    Expression<bool>? interestLowest,
    Expression<String>? interestSince,
    Expression<String>? interestUntil,
    Expression<String>? depositStart,
    Expression<String>? depositEnd,
    Expression<String>? interestBefore,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (openingBalance != null) 'opening_balance': openingBalance,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (currency != null) 'currency': currency,
      if (separate != null) 'separate': separate,
      if (earnsInterest != null) 'earns_interest': earnsInterest,
      if (interestRate != null) 'interest_rate': interestRate,
      if (interestTax != null) 'interest_tax': interestTax,
      if (interestMonths != null) 'interest_months': interestMonths,
      if (interestDay != null) 'interest_day': interestDay,
      if (interestMonth != null) 'interest_month': interestMonth,
      if (interestLowest != null) 'interest_lowest': interestLowest,
      if (interestSince != null) 'interest_since': interestSince,
      if (interestUntil != null) 'interest_until': interestUntil,
      if (depositStart != null) 'deposit_start': depositStart,
      if (depositEnd != null) 'deposit_end': depositEnd,
      if (interestBefore != null) 'interest_before': interestBefore,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<int>? openingBalance,
    Value<int>? position,
    Value<bool>? archived,
    Value<DateTime>? updatedAt,
    Value<String?>? currency,
    Value<bool>? separate,
    Value<bool>? earnsInterest,
    Value<int?>? interestRate,
    Value<int>? interestTax,
    Value<int>? interestMonths,
    Value<int?>? interestDay,
    Value<int>? interestMonth,
    Value<bool>? interestLowest,
    Value<String?>? interestSince,
    Value<String?>? interestUntil,
    Value<String?>? depositStart,
    Value<String?>? depositEnd,
    Value<String?>? interestBefore,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      openingBalance: openingBalance ?? this.openingBalance,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      updatedAt: updatedAt ?? this.updatedAt,
      currency: currency ?? this.currency,
      separate: separate ?? this.separate,
      earnsInterest: earnsInterest ?? this.earnsInterest,
      interestRate: interestRate ?? this.interestRate,
      interestTax: interestTax ?? this.interestTax,
      interestMonths: interestMonths ?? this.interestMonths,
      interestDay: interestDay ?? this.interestDay,
      interestMonth: interestMonth ?? this.interestMonth,
      interestLowest: interestLowest ?? this.interestLowest,
      interestSince: interestSince ?? this.interestSince,
      interestUntil: interestUntil ?? this.interestUntil,
      depositStart: depositStart ?? this.depositStart,
      depositEnd: depositEnd ?? this.depositEnd,
      interestBefore: interestBefore ?? this.interestBefore,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (openingBalance.present) {
      map['opening_balance'] = Variable<int>(openingBalance.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (separate.present) {
      map['separate'] = Variable<bool>(separate.value);
    }
    if (earnsInterest.present) {
      map['earns_interest'] = Variable<bool>(earnsInterest.value);
    }
    if (interestRate.present) {
      map['interest_rate'] = Variable<int>(interestRate.value);
    }
    if (interestTax.present) {
      map['interest_tax'] = Variable<int>(interestTax.value);
    }
    if (interestMonths.present) {
      map['interest_months'] = Variable<int>(interestMonths.value);
    }
    if (interestDay.present) {
      map['interest_day'] = Variable<int>(interestDay.value);
    }
    if (interestMonth.present) {
      map['interest_month'] = Variable<int>(interestMonth.value);
    }
    if (interestLowest.present) {
      map['interest_lowest'] = Variable<bool>(interestLowest.value);
    }
    if (interestSince.present) {
      map['interest_since'] = Variable<String>(interestSince.value);
    }
    if (interestUntil.present) {
      map['interest_until'] = Variable<String>(interestUntil.value);
    }
    if (depositStart.present) {
      map['deposit_start'] = Variable<String>(depositStart.value);
    }
    if (depositEnd.present) {
      map['deposit_end'] = Variable<String>(depositEnd.value);
    }
    if (interestBefore.present) {
      map['interest_before'] = Variable<String>(interestBefore.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('currency: $currency, ')
          ..write('separate: $separate, ')
          ..write('earnsInterest: $earnsInterest, ')
          ..write('interestRate: $interestRate, ')
          ..write('interestTax: $interestTax, ')
          ..write('interestMonths: $interestMonths, ')
          ..write('interestDay: $interestDay, ')
          ..write('interestMonth: $interestMonth, ')
          ..write('interestLowest: $interestLowest, ')
          ..write('interestSince: $interestSince, ')
          ..write('interestUntil: $interestUntil, ')
          ..write('depositStart: $depositStart, ')
          ..write('depositEnd: $depositEnd, ')
          ..write('interestBefore: $interestBefore, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($CategoriesTable.$convertertype);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    name,
    icon,
    color,
    position,
    archived,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: $CategoriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $convertertype =
      const EnumNameConverter<EntryType>(EntryType.values);
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final EntryType type;
  final String name;
  final String icon;
  final int color;
  final int position;
  final bool archived;
  final DateTime updatedAt;
  const CategoryRow({
    required this.id,
    required this.type,
    required this.name,
    required this.icon,
    required this.color,
    required this.position,
    required this.archived,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['type'] = Variable<String>(
        $CategoriesTable.$convertertype.toSql(type),
      );
    }
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color'] = Variable<int>(color);
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      type: Value(type),
      name: Value(name),
      icon: Value(icon),
      color: Value(color),
      position: Value(position),
      archived: Value(archived),
      updatedAt: Value(updatedAt),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      type: $CategoriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      color: serializer.fromJson<int>(json['color']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(
        $CategoriesTable.$convertertype.toJson(type),
      ),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'color': serializer.toJson<int>(color),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CategoryRow copyWith({
    String? id,
    EntryType? type,
    String? name,
    String? icon,
    int? color,
    int? position,
    bool? archived,
    DateTime? updatedAt,
  }) => CategoryRow(
    id: id ?? this.id,
    type: type ?? this.type,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    position: position ?? this.position,
    archived: archived ?? this.archived,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, type, name, icon, color, position, archived, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.position == this.position &&
          other.archived == this.archived &&
          other.updatedAt == this.updatedAt);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<EntryType> type;
  final Value<String> name;
  final Value<String> icon;
  final Value<int> color;
  final Value<int> position;
  final Value<bool> archived;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required EntryType type,
    required String name,
    required String icon,
    required int color,
    required int position,
    this.archived = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       name = Value(name),
       icon = Value(icon),
       color = Value(color),
       position = Value(position),
       updatedAt = Value(updatedAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? color,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<EntryType>? type,
    Value<String>? name,
    Value<String>? icon,
    Value<int>? color,
    Value<int>? position,
    Value<bool>? archived,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $CategoriesTable.$convertertype.toSql(type.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final String id;
  final String name;
  final DateTime updatedAt;
  const TagRow({required this.id, required this.name, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      name: Value(name),
      updatedAt: Value(updatedAt),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TagRow copyWith({String? id, String? name, DateTime? updatedAt}) => TagRow(
    id: id ?? this.id,
    name: name ?? this.name,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TagRow copyWithCompanion(TagsCompanion data) {
    return TagRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.updatedAt == this.updatedAt);
}

class TagsCompanion extends UpdateCompanion<TagRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String name,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<TagRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntriesTable extends Entries with TableInfo<$EntriesTable, EntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($EntriesTable.$convertertype);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _localTimeMeta = const VerificationMeta(
    'localTime',
  );
  @override
  late final GeneratedColumn<String> localTime = GeneratedColumn<String>(
    'local_time',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pendingMeta = const VerificationMeta(
    'pending',
  );
  @override
  late final GeneratedColumn<bool> pending = GeneratedColumn<bool>(
    'pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _toAmountMeta = const VerificationMeta(
    'toAmount',
  );
  @override
  late final GeneratedColumn<int> toAmount = GeneratedColumn<int>(
    'to_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    amount,
    accountId,
    toAccountId,
    categoryId,
    localTime,
    note,
    source,
    updatedAt,
    deletedAt,
    pending,
    toAmount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('local_time')) {
      context.handle(
        _localTimeMeta,
        localTime.isAcceptableOrUnknown(data['local_time']!, _localTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_localTimeMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('pending')) {
      context.handle(
        _pendingMeta,
        pending.isAcceptableOrUnknown(data['pending']!, _pendingMeta),
      );
    }
    if (data.containsKey('to_amount')) {
      context.handle(
        _toAmountMeta,
        toAmount.isAcceptableOrUnknown(data['to_amount']!, _toAmountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: $EntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      localTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_time'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      pending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pending'],
      )!,
      toAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_amount'],
      ),
    );
  }

  @override
  $EntriesTable createAlias(String alias) {
    return $EntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $convertertype =
      const EnumNameConverter<EntryType>(EntryType.values);
}

class EntryRow extends DataClass implements Insertable<EntryRow> {
  final String id;
  final EntryType type;
  final int amount;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;

  /// The clock time where it happened, as `2026-12-28T13:45`. It has no time
  /// zone, so a record keeps its date when the phone travels.
  final String localTime;
  final String note;
  final String source;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Waits for approval. Added in version 2.
  final bool pending;

  /// What arrived, for a transfer between two currencies. Added in version 4.
  final int? toAmount;
  const EntryRow({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    required this.localTime,
    required this.note,
    required this.source,
    required this.updatedAt,
    this.deletedAt,
    required this.pending,
    this.toAmount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['type'] = Variable<String>($EntriesTable.$convertertype.toSql(type));
    }
    map['amount'] = Variable<int>(amount);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['local_time'] = Variable<String>(localTime);
    map['note'] = Variable<String>(note);
    map['source'] = Variable<String>(source);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['pending'] = Variable<bool>(pending);
    if (!nullToAbsent || toAmount != null) {
      map['to_amount'] = Variable<int>(toAmount);
    }
    return map;
  }

  EntriesCompanion toCompanion(bool nullToAbsent) {
    return EntriesCompanion(
      id: Value(id),
      type: Value(type),
      amount: Value(amount),
      accountId: Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      localTime: Value(localTime),
      note: Value(note),
      source: Value(source),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      pending: Value(pending),
      toAmount: toAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(toAmount),
    );
  }

  factory EntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryRow(
      id: serializer.fromJson<String>(json['id']),
      type: $EntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      amount: serializer.fromJson<int>(json['amount']),
      accountId: serializer.fromJson<String>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      localTime: serializer.fromJson<String>(json['localTime']),
      note: serializer.fromJson<String>(json['note']),
      source: serializer.fromJson<String>(json['source']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      pending: serializer.fromJson<bool>(json['pending']),
      toAmount: serializer.fromJson<int?>(json['toAmount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(
        $EntriesTable.$convertertype.toJson(type),
      ),
      'amount': serializer.toJson<int>(amount),
      'accountId': serializer.toJson<String>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'localTime': serializer.toJson<String>(localTime),
      'note': serializer.toJson<String>(note),
      'source': serializer.toJson<String>(source),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'pending': serializer.toJson<bool>(pending),
      'toAmount': serializer.toJson<int?>(toAmount),
    };
  }

  EntryRow copyWith({
    String? id,
    EntryType? type,
    int? amount,
    String? accountId,
    Value<String?> toAccountId = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    String? localTime,
    String? note,
    String? source,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? pending,
    Value<int?> toAmount = const Value.absent(),
  }) => EntryRow(
    id: id ?? this.id,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    localTime: localTime ?? this.localTime,
    note: note ?? this.note,
    source: source ?? this.source,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    pending: pending ?? this.pending,
    toAmount: toAmount.present ? toAmount.value : this.toAmount,
  );
  EntryRow copyWithCompanion(EntriesCompanion data) {
    return EntryRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      localTime: data.localTime.present ? data.localTime.value : this.localTime,
      note: data.note.present ? data.note.value : this.note,
      source: data.source.present ? data.source.value : this.source,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      pending: data.pending.present ? data.pending.value : this.pending,
      toAmount: data.toAmount.present ? data.toAmount.value : this.toAmount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('localTime: $localTime, ')
          ..write('note: $note, ')
          ..write('source: $source, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('pending: $pending, ')
          ..write('toAmount: $toAmount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    amount,
    accountId,
    toAccountId,
    categoryId,
    localTime,
    note,
    source,
    updatedAt,
    deletedAt,
    pending,
    toAmount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.categoryId == this.categoryId &&
          other.localTime == this.localTime &&
          other.note == this.note &&
          other.source == this.source &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.pending == this.pending &&
          other.toAmount == this.toAmount);
}

class EntriesCompanion extends UpdateCompanion<EntryRow> {
  final Value<String> id;
  final Value<EntryType> type;
  final Value<int> amount;
  final Value<String> accountId;
  final Value<String?> toAccountId;
  final Value<String?> categoryId;
  final Value<String> localTime;
  final Value<String> note;
  final Value<String> source;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> pending;
  final Value<int?> toAmount;
  final Value<int> rowid;
  const EntriesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.localTime = const Value.absent(),
    this.note = const Value.absent(),
    this.source = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.pending = const Value.absent(),
    this.toAmount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntriesCompanion.insert({
    required String id,
    required EntryType type,
    required int amount,
    required String accountId,
    this.toAccountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    required String localTime,
    this.note = const Value.absent(),
    this.source = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.pending = const Value.absent(),
    this.toAmount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       amount = Value(amount),
       accountId = Value(accountId),
       localTime = Value(localTime),
       updatedAt = Value(updatedAt);
  static Insertable<EntryRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<String>? categoryId,
    Expression<String>? localTime,
    Expression<String>? note,
    Expression<String>? source,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? pending,
    Expression<int>? toAmount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (categoryId != null) 'category_id': categoryId,
      if (localTime != null) 'local_time': localTime,
      if (note != null) 'note': note,
      if (source != null) 'source': source,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (pending != null) 'pending': pending,
      if (toAmount != null) 'to_amount': toAmount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntriesCompanion copyWith({
    Value<String>? id,
    Value<EntryType>? type,
    Value<int>? amount,
    Value<String>? accountId,
    Value<String?>? toAccountId,
    Value<String?>? categoryId,
    Value<String>? localTime,
    Value<String>? note,
    Value<String>? source,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? pending,
    Value<int?>? toAmount,
    Value<int>? rowid,
  }) {
    return EntriesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      localTime: localTime ?? this.localTime,
      note: note ?? this.note,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      pending: pending ?? this.pending,
      toAmount: toAmount ?? this.toAmount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $EntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (localTime.present) {
      map['local_time'] = Variable<String>(localTime.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (pending.present) {
      map['pending'] = Variable<bool>(pending.value);
    }
    if (toAmount.present) {
      map['to_amount'] = Variable<int>(toAmount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('localTime: $localTime, ')
          ..write('note: $note, ')
          ..write('source: $source, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('pending: $pending, ')
          ..write('toAmount: $toAmount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntryTagsTable extends EntryTags
    with TableInfo<$EntryTagsTable, EntryTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [entryId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, tagId};
  @override
  EntryTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryTagRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $EntryTagsTable createAlias(String alias) {
    return $EntryTagsTable(attachedDatabase, alias);
  }
}

class EntryTagRow extends DataClass implements Insertable<EntryTagRow> {
  final String entryId;
  final String tagId;
  const EntryTagRow({required this.entryId, required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  EntryTagsCompanion toCompanion(bool nullToAbsent) {
    return EntryTagsCompanion(entryId: Value(entryId), tagId: Value(tagId));
  }

  factory EntryTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryTagRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  EntryTagRow copyWith({String? entryId, String? tagId}) =>
      EntryTagRow(entryId: entryId ?? this.entryId, tagId: tagId ?? this.tagId);
  EntryTagRow copyWithCompanion(EntryTagsCompanion data) {
    return EntryTagRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryTagRow(')
          ..write('entryId: $entryId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryTagRow &&
          other.entryId == this.entryId &&
          other.tagId == this.tagId);
}

class EntryTagsCompanion extends UpdateCompanion<EntryTagRow> {
  final Value<String> entryId;
  final Value<String> tagId;
  final Value<int> rowid;
  const EntryTagsCompanion({
    this.entryId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryTagsCompanion.insert({
    required String entryId,
    required String tagId,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       tagId = Value(tagId);
  static Insertable<EntryTagRow> custom({
    Expression<String>? entryId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryTagsCompanion copyWith({
    Value<String>? entryId,
    Value<String>? tagId,
    Value<int>? rowid,
  }) {
    return EntryTagsCompanion(
      entryId: entryId ?? this.entryId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryTagsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, BudgetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spendingLimitMeta = const VerificationMeta(
    'spendingLimit',
  );
  @override
  late final GeneratedColumn<int> spendingLimit = GeneratedColumn<int>(
    'spending_limit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setAsideMeta = const VerificationMeta(
    'setAside',
  );
  @override
  late final GeneratedColumn<bool> setAside = GeneratedColumn<bool>(
    'set_aside',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("set_aside" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _automaticMeta = const VerificationMeta(
    'automatic',
  );
  @override
  late final GeneratedColumn<bool> automatic = GeneratedColumn<bool>(
    'automatic',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("automatic" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    spendingLimit,
    setAside,
    automatic,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('spending_limit')) {
      context.handle(
        _spendingLimitMeta,
        spendingLimit.isAcceptableOrUnknown(
          data['spending_limit']!,
          _spendingLimitMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_spendingLimitMeta);
    }
    if (data.containsKey('set_aside')) {
      context.handle(
        _setAsideMeta,
        setAside.isAcceptableOrUnknown(data['set_aside']!, _setAsideMeta),
      );
    }
    if (data.containsKey('automatic')) {
      context.handle(
        _automaticMeta,
        automatic.isAcceptableOrUnknown(data['automatic']!, _automaticMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      spendingLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spending_limit'],
      )!,
      setAside: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}set_aside'],
      )!,
      automatic: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}automatic'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }
}

class BudgetRow extends DataClass implements Insertable<BudgetRow> {
  final String id;

  /// Set for templates only.
  final String? name;
  final int spendingLimit;
  final bool setAside;
  final bool automatic;
  final DateTime updatedAt;
  const BudgetRow({
    required this.id,
    this.name,
    required this.spendingLimit,
    required this.setAside,
    required this.automatic,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['spending_limit'] = Variable<int>(spendingLimit);
    map['set_aside'] = Variable<bool>(setAside);
    map['automatic'] = Variable<bool>(automatic);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      spendingLimit: Value(spendingLimit),
      setAside: Value(setAside),
      automatic: Value(automatic),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      spendingLimit: serializer.fromJson<int>(json['spendingLimit']),
      setAside: serializer.fromJson<bool>(json['setAside']),
      automatic: serializer.fromJson<bool>(json['automatic']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String?>(name),
      'spendingLimit': serializer.toJson<int>(spendingLimit),
      'setAside': serializer.toJson<bool>(setAside),
      'automatic': serializer.toJson<bool>(automatic),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BudgetRow copyWith({
    String? id,
    Value<String?> name = const Value.absent(),
    int? spendingLimit,
    bool? setAside,
    bool? automatic,
    DateTime? updatedAt,
  }) => BudgetRow(
    id: id ?? this.id,
    name: name.present ? name.value : this.name,
    spendingLimit: spendingLimit ?? this.spendingLimit,
    setAside: setAside ?? this.setAside,
    automatic: automatic ?? this.automatic,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetRow copyWithCompanion(BudgetsCompanion data) {
    return BudgetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      spendingLimit: data.spendingLimit.present
          ? data.spendingLimit.value
          : this.spendingLimit,
      setAside: data.setAside.present ? data.setAside.value : this.setAside,
      automatic: data.automatic.present ? data.automatic.value : this.automatic,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('spendingLimit: $spendingLimit, ')
          ..write('setAside: $setAside, ')
          ..write('automatic: $automatic, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, spendingLimit, setAside, automatic, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.spendingLimit == this.spendingLimit &&
          other.setAside == this.setAside &&
          other.automatic == this.automatic &&
          other.updatedAt == this.updatedAt);
}

class BudgetsCompanion extends UpdateCompanion<BudgetRow> {
  final Value<String> id;
  final Value<String?> name;
  final Value<int> spendingLimit;
  final Value<bool> setAside;
  final Value<bool> automatic;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.spendingLimit = const Value.absent(),
    this.setAside = const Value.absent(),
    this.automatic = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetsCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    required int spendingLimit,
    this.setAside = const Value.absent(),
    this.automatic = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       spendingLimit = Value(spendingLimit),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? spendingLimit,
    Expression<bool>? setAside,
    Expression<bool>? automatic,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (spendingLimit != null) 'spending_limit': spendingLimit,
      if (setAside != null) 'set_aside': setAside,
      if (automatic != null) 'automatic': automatic,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetsCompanion copyWith({
    Value<String>? id,
    Value<String?>? name,
    Value<int>? spendingLimit,
    Value<bool>? setAside,
    Value<bool>? automatic,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      spendingLimit: spendingLimit ?? this.spendingLimit,
      setAside: setAside ?? this.setAside,
      automatic: automatic ?? this.automatic,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (spendingLimit.present) {
      map['spending_limit'] = Variable<int>(spendingLimit.value);
    }
    if (setAside.present) {
      map['set_aside'] = Variable<bool>(setAside.value);
    }
    if (automatic.present) {
      map['automatic'] = Variable<bool>(automatic.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('spendingLimit: $spendingLimit, ')
          ..write('setAside: $setAside, ')
          ..write('automatic: $automatic, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetCategoriesTable extends BudgetCategories
    with TableInfo<$BudgetCategoriesTable, BudgetCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _budgetIdMeta = const VerificationMeta(
    'budgetId',
  );
  @override
  late final GeneratedColumn<String> budgetId = GeneratedColumn<String>(
    'budget_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES budgets (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _spendingLimitMeta = const VerificationMeta(
    'spendingLimit',
  );
  @override
  late final GeneratedColumn<int> spendingLimit = GeneratedColumn<int>(
    'spending_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [budgetId, categoryId, spendingLimit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetCategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('budget_id')) {
      context.handle(
        _budgetIdMeta,
        budgetId.isAcceptableOrUnknown(data['budget_id']!, _budgetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_budgetIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('spending_limit')) {
      context.handle(
        _spendingLimitMeta,
        spendingLimit.isAcceptableOrUnknown(
          data['spending_limit']!,
          _spendingLimitMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {budgetId, categoryId};
  @override
  BudgetCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetCategoryRow(
      budgetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}budget_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      spendingLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spending_limit'],
      ),
    );
  }

  @override
  $BudgetCategoriesTable createAlias(String alias) {
    return $BudgetCategoriesTable(attachedDatabase, alias);
  }
}

class BudgetCategoryRow extends DataClass
    implements Insertable<BudgetCategoryRow> {
  final String budgetId;
  final String categoryId;
  final int? spendingLimit;
  const BudgetCategoryRow({
    required this.budgetId,
    required this.categoryId,
    this.spendingLimit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['budget_id'] = Variable<String>(budgetId);
    map['category_id'] = Variable<String>(categoryId);
    if (!nullToAbsent || spendingLimit != null) {
      map['spending_limit'] = Variable<int>(spendingLimit);
    }
    return map;
  }

  BudgetCategoriesCompanion toCompanion(bool nullToAbsent) {
    return BudgetCategoriesCompanion(
      budgetId: Value(budgetId),
      categoryId: Value(categoryId),
      spendingLimit: spendingLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(spendingLimit),
    );
  }

  factory BudgetCategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetCategoryRow(
      budgetId: serializer.fromJson<String>(json['budgetId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      spendingLimit: serializer.fromJson<int?>(json['spendingLimit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'budgetId': serializer.toJson<String>(budgetId),
      'categoryId': serializer.toJson<String>(categoryId),
      'spendingLimit': serializer.toJson<int?>(spendingLimit),
    };
  }

  BudgetCategoryRow copyWith({
    String? budgetId,
    String? categoryId,
    Value<int?> spendingLimit = const Value.absent(),
  }) => BudgetCategoryRow(
    budgetId: budgetId ?? this.budgetId,
    categoryId: categoryId ?? this.categoryId,
    spendingLimit: spendingLimit.present
        ? spendingLimit.value
        : this.spendingLimit,
  );
  BudgetCategoryRow copyWithCompanion(BudgetCategoriesCompanion data) {
    return BudgetCategoryRow(
      budgetId: data.budgetId.present ? data.budgetId.value : this.budgetId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      spendingLimit: data.spendingLimit.present
          ? data.spendingLimit.value
          : this.spendingLimit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetCategoryRow(')
          ..write('budgetId: $budgetId, ')
          ..write('categoryId: $categoryId, ')
          ..write('spendingLimit: $spendingLimit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(budgetId, categoryId, spendingLimit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetCategoryRow &&
          other.budgetId == this.budgetId &&
          other.categoryId == this.categoryId &&
          other.spendingLimit == this.spendingLimit);
}

class BudgetCategoriesCompanion extends UpdateCompanion<BudgetCategoryRow> {
  final Value<String> budgetId;
  final Value<String> categoryId;
  final Value<int?> spendingLimit;
  final Value<int> rowid;
  const BudgetCategoriesCompanion({
    this.budgetId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.spendingLimit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetCategoriesCompanion.insert({
    required String budgetId,
    required String categoryId,
    this.spendingLimit = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : budgetId = Value(budgetId),
       categoryId = Value(categoryId);
  static Insertable<BudgetCategoryRow> custom({
    Expression<String>? budgetId,
    Expression<String>? categoryId,
    Expression<int>? spendingLimit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (budgetId != null) 'budget_id': budgetId,
      if (categoryId != null) 'category_id': categoryId,
      if (spendingLimit != null) 'spending_limit': spendingLimit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetCategoriesCompanion copyWith({
    Value<String>? budgetId,
    Value<String>? categoryId,
    Value<int?>? spendingLimit,
    Value<int>? rowid,
  }) {
    return BudgetCategoriesCompanion(
      budgetId: budgetId ?? this.budgetId,
      categoryId: categoryId ?? this.categoryId,
      spendingLimit: spendingLimit ?? this.spendingLimit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (budgetId.present) {
      map['budget_id'] = Variable<String>(budgetId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (spendingLimit.present) {
      map['spending_limit'] = Variable<int>(spendingLimit.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetCategoriesCompanion(')
          ..write('budgetId: $budgetId, ')
          ..write('categoryId: $categoryId, ')
          ..write('spendingLimit: $spendingLimit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringItemsTable extends RecurringItems
    with TableInfo<$RecurringItemsTable, RecurringRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($RecurringItemsTable.$convertertype);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Repeat, String> repeat =
      GeneratedColumn<String>(
        'repeat',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Repeat>($RecurringItemsTable.$converterrepeat);
  static const VerificationMeta _everyMeta = const VerificationMeta('every');
  @override
  late final GeneratedColumn<int> every = GeneratedColumn<int>(
    'every',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _asksMeta = const VerificationMeta('asks');
  @override
  late final GeneratedColumn<bool> asks = GeneratedColumn<bool>(
    'asks',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("asks" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pausedMeta = const VerificationMeta('paused');
  @override
  late final GeneratedColumn<bool> paused = GeneratedColumn<bool>(
    'paused',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("paused" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _addedUntilMeta = const VerificationMeta(
    'addedUntil',
  );
  @override
  late final GeneratedColumn<String> addedUntil = GeneratedColumn<String>(
    'added_until',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remindMeta = const VerificationMeta('remind');
  @override
  late final GeneratedColumn<bool> remind = GeneratedColumn<bool>(
    'remind',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    amount,
    accountId,
    categoryId,
    note,
    startDate,
    repeat,
    every,
    endDate,
    asks,
    paused,
    addedUntil,
    updatedAt,
    remind,
    toAccountId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('every')) {
      context.handle(
        _everyMeta,
        every.isAcceptableOrUnknown(data['every']!, _everyMeta),
      );
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('asks')) {
      context.handle(
        _asksMeta,
        asks.isAcceptableOrUnknown(data['asks']!, _asksMeta),
      );
    }
    if (data.containsKey('paused')) {
      context.handle(
        _pausedMeta,
        paused.isAcceptableOrUnknown(data['paused']!, _pausedMeta),
      );
    }
    if (data.containsKey('added_until')) {
      context.handle(
        _addedUntilMeta,
        addedUntil.isAcceptableOrUnknown(data['added_until']!, _addedUntilMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('remind')) {
      context.handle(
        _remindMeta,
        remind.isAcceptableOrUnknown(data['remind']!, _remindMeta),
      );
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: $RecurringItemsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      )!,
      repeat: $RecurringItemsTable.$converterrepeat.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}repeat'],
        )!,
      ),
      every: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}every'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      ),
      asks: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}asks'],
      )!,
      paused: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}paused'],
      )!,
      addedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}added_until'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      remind: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remind'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
    );
  }

  @override
  $RecurringItemsTable createAlias(String alias) {
    return $RecurringItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $convertertype =
      const EnumNameConverter<EntryType>(EntryType.values);
  static JsonTypeConverter2<Repeat, String, String> $converterrepeat =
      const EnumNameConverter<Repeat>(Repeat.values);
}

class RecurringRow extends DataClass implements Insertable<RecurringRow> {
  final String id;
  final EntryType type;
  final int amount;
  final String accountId;

  /// See [Recurring.categoryId], as a transfer has to have one here too.
  final String categoryId;
  final String note;
  final String startDate;
  final Repeat repeat;
  final int every;
  final String? endDate;
  final bool asks;
  final bool paused;
  final String? addedUntil;
  final DateTime updatedAt;

  /// Whether a bill is in the reminders of bills. Added in version 6.
  final bool remind;

  /// Set for transfers only. Added in version 8.
  final String? toAccountId;
  const RecurringRow({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.categoryId,
    required this.note,
    required this.startDate,
    required this.repeat,
    required this.every,
    this.endDate,
    required this.asks,
    required this.paused,
    this.addedUntil,
    required this.updatedAt,
    required this.remind,
    this.toAccountId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['type'] = Variable<String>(
        $RecurringItemsTable.$convertertype.toSql(type),
      );
    }
    map['amount'] = Variable<int>(amount);
    map['account_id'] = Variable<String>(accountId);
    map['category_id'] = Variable<String>(categoryId);
    map['note'] = Variable<String>(note);
    map['start_date'] = Variable<String>(startDate);
    {
      map['repeat'] = Variable<String>(
        $RecurringItemsTable.$converterrepeat.toSql(repeat),
      );
    }
    map['every'] = Variable<int>(every);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    map['asks'] = Variable<bool>(asks);
    map['paused'] = Variable<bool>(paused);
    if (!nullToAbsent || addedUntil != null) {
      map['added_until'] = Variable<String>(addedUntil);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['remind'] = Variable<bool>(remind);
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    return map;
  }

  RecurringItemsCompanion toCompanion(bool nullToAbsent) {
    return RecurringItemsCompanion(
      id: Value(id),
      type: Value(type),
      amount: Value(amount),
      accountId: Value(accountId),
      categoryId: Value(categoryId),
      note: Value(note),
      startDate: Value(startDate),
      repeat: Value(repeat),
      every: Value(every),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      asks: Value(asks),
      paused: Value(paused),
      addedUntil: addedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(addedUntil),
      updatedAt: Value(updatedAt),
      remind: Value(remind),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
    );
  }

  factory RecurringRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringRow(
      id: serializer.fromJson<String>(json['id']),
      type: $RecurringItemsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      amount: serializer.fromJson<int>(json['amount']),
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      note: serializer.fromJson<String>(json['note']),
      startDate: serializer.fromJson<String>(json['startDate']),
      repeat: $RecurringItemsTable.$converterrepeat.fromJson(
        serializer.fromJson<String>(json['repeat']),
      ),
      every: serializer.fromJson<int>(json['every']),
      endDate: serializer.fromJson<String?>(json['endDate']),
      asks: serializer.fromJson<bool>(json['asks']),
      paused: serializer.fromJson<bool>(json['paused']),
      addedUntil: serializer.fromJson<String?>(json['addedUntil']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      remind: serializer.fromJson<bool>(json['remind']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(
        $RecurringItemsTable.$convertertype.toJson(type),
      ),
      'amount': serializer.toJson<int>(amount),
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String>(categoryId),
      'note': serializer.toJson<String>(note),
      'startDate': serializer.toJson<String>(startDate),
      'repeat': serializer.toJson<String>(
        $RecurringItemsTable.$converterrepeat.toJson(repeat),
      ),
      'every': serializer.toJson<int>(every),
      'endDate': serializer.toJson<String?>(endDate),
      'asks': serializer.toJson<bool>(asks),
      'paused': serializer.toJson<bool>(paused),
      'addedUntil': serializer.toJson<String?>(addedUntil),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'remind': serializer.toJson<bool>(remind),
      'toAccountId': serializer.toJson<String?>(toAccountId),
    };
  }

  RecurringRow copyWith({
    String? id,
    EntryType? type,
    int? amount,
    String? accountId,
    String? categoryId,
    String? note,
    String? startDate,
    Repeat? repeat,
    int? every,
    Value<String?> endDate = const Value.absent(),
    bool? asks,
    bool? paused,
    Value<String?> addedUntil = const Value.absent(),
    DateTime? updatedAt,
    bool? remind,
    Value<String?> toAccountId = const Value.absent(),
  }) => RecurringRow(
    id: id ?? this.id,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    accountId: accountId ?? this.accountId,
    categoryId: categoryId ?? this.categoryId,
    note: note ?? this.note,
    startDate: startDate ?? this.startDate,
    repeat: repeat ?? this.repeat,
    every: every ?? this.every,
    endDate: endDate.present ? endDate.value : this.endDate,
    asks: asks ?? this.asks,
    paused: paused ?? this.paused,
    addedUntil: addedUntil.present ? addedUntil.value : this.addedUntil,
    updatedAt: updatedAt ?? this.updatedAt,
    remind: remind ?? this.remind,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
  );
  RecurringRow copyWithCompanion(RecurringItemsCompanion data) {
    return RecurringRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      note: data.note.present ? data.note.value : this.note,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      repeat: data.repeat.present ? data.repeat.value : this.repeat,
      every: data.every.present ? data.every.value : this.every,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      asks: data.asks.present ? data.asks.value : this.asks,
      paused: data.paused.present ? data.paused.value : this.paused,
      addedUntil: data.addedUntil.present
          ? data.addedUntil.value
          : this.addedUntil,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      remind: data.remind.present ? data.remind.value : this.remind,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('startDate: $startDate, ')
          ..write('repeat: $repeat, ')
          ..write('every: $every, ')
          ..write('endDate: $endDate, ')
          ..write('asks: $asks, ')
          ..write('paused: $paused, ')
          ..write('addedUntil: $addedUntil, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('remind: $remind, ')
          ..write('toAccountId: $toAccountId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    amount,
    accountId,
    categoryId,
    note,
    startDate,
    repeat,
    every,
    endDate,
    asks,
    paused,
    addedUntil,
    updatedAt,
    remind,
    toAccountId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId &&
          other.note == this.note &&
          other.startDate == this.startDate &&
          other.repeat == this.repeat &&
          other.every == this.every &&
          other.endDate == this.endDate &&
          other.asks == this.asks &&
          other.paused == this.paused &&
          other.addedUntil == this.addedUntil &&
          other.updatedAt == this.updatedAt &&
          other.remind == this.remind &&
          other.toAccountId == this.toAccountId);
}

class RecurringItemsCompanion extends UpdateCompanion<RecurringRow> {
  final Value<String> id;
  final Value<EntryType> type;
  final Value<int> amount;
  final Value<String> accountId;
  final Value<String> categoryId;
  final Value<String> note;
  final Value<String> startDate;
  final Value<Repeat> repeat;
  final Value<int> every;
  final Value<String?> endDate;
  final Value<bool> asks;
  final Value<bool> paused;
  final Value<String?> addedUntil;
  final Value<DateTime> updatedAt;
  final Value<bool> remind;
  final Value<String?> toAccountId;
  final Value<int> rowid;
  const RecurringItemsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.note = const Value.absent(),
    this.startDate = const Value.absent(),
    this.repeat = const Value.absent(),
    this.every = const Value.absent(),
    this.endDate = const Value.absent(),
    this.asks = const Value.absent(),
    this.paused = const Value.absent(),
    this.addedUntil = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.remind = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringItemsCompanion.insert({
    required String id,
    required EntryType type,
    required int amount,
    required String accountId,
    required String categoryId,
    this.note = const Value.absent(),
    required String startDate,
    required Repeat repeat,
    this.every = const Value.absent(),
    this.endDate = const Value.absent(),
    this.asks = const Value.absent(),
    this.paused = const Value.absent(),
    this.addedUntil = const Value.absent(),
    required DateTime updatedAt,
    this.remind = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       amount = Value(amount),
       accountId = Value(accountId),
       categoryId = Value(categoryId),
       startDate = Value(startDate),
       repeat = Value(repeat),
       updatedAt = Value(updatedAt);
  static Insertable<RecurringRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<String>? note,
    Expression<String>? startDate,
    Expression<String>? repeat,
    Expression<int>? every,
    Expression<String>? endDate,
    Expression<bool>? asks,
    Expression<bool>? paused,
    Expression<String>? addedUntil,
    Expression<DateTime>? updatedAt,
    Expression<bool>? remind,
    Expression<String>? toAccountId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (note != null) 'note': note,
      if (startDate != null) 'start_date': startDate,
      if (repeat != null) 'repeat': repeat,
      if (every != null) 'every': every,
      if (endDate != null) 'end_date': endDate,
      if (asks != null) 'asks': asks,
      if (paused != null) 'paused': paused,
      if (addedUntil != null) 'added_until': addedUntil,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (remind != null) 'remind': remind,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringItemsCompanion copyWith({
    Value<String>? id,
    Value<EntryType>? type,
    Value<int>? amount,
    Value<String>? accountId,
    Value<String>? categoryId,
    Value<String>? note,
    Value<String>? startDate,
    Value<Repeat>? repeat,
    Value<int>? every,
    Value<String?>? endDate,
    Value<bool>? asks,
    Value<bool>? paused,
    Value<String?>? addedUntil,
    Value<DateTime>? updatedAt,
    Value<bool>? remind,
    Value<String?>? toAccountId,
    Value<int>? rowid,
  }) {
    return RecurringItemsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      startDate: startDate ?? this.startDate,
      repeat: repeat ?? this.repeat,
      every: every ?? this.every,
      endDate: endDate ?? this.endDate,
      asks: asks ?? this.asks,
      paused: paused ?? this.paused,
      addedUntil: addedUntil ?? this.addedUntil,
      updatedAt: updatedAt ?? this.updatedAt,
      remind: remind ?? this.remind,
      toAccountId: toAccountId ?? this.toAccountId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $RecurringItemsTable.$convertertype.toSql(type.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (repeat.present) {
      map['repeat'] = Variable<String>(
        $RecurringItemsTable.$converterrepeat.toSql(repeat.value),
      );
    }
    if (every.present) {
      map['every'] = Variable<int>(every.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (asks.present) {
      map['asks'] = Variable<bool>(asks.value);
    }
    if (paused.present) {
      map['paused'] = Variable<bool>(paused.value);
    }
    if (addedUntil.present) {
      map['added_until'] = Variable<String>(addedUntil.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (remind.present) {
      map['remind'] = Variable<bool>(remind.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringItemsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('note: $note, ')
          ..write('startDate: $startDate, ')
          ..write('repeat: $repeat, ')
          ..write('every: $every, ')
          ..write('endDate: $endDate, ')
          ..write('asks: $asks, ')
          ..write('paused: $paused, ')
          ..write('addedUntil: $addedUntil, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('remind: $remind, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringTagsTable extends RecurringTags
    with TableInfo<$RecurringTagsTable, RecurringTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recurringIdMeta = const VerificationMeta(
    'recurringId',
  );
  @override
  late final GeneratedColumn<String> recurringId = GeneratedColumn<String>(
    'recurring_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recurring_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [recurringId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('recurring_id')) {
      context.handle(
        _recurringIdMeta,
        recurringId.isAcceptableOrUnknown(
          data['recurring_id']!,
          _recurringIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recurringIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recurringId, tagId};
  @override
  RecurringTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringTagRow(
      recurringId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurring_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $RecurringTagsTable createAlias(String alias) {
    return $RecurringTagsTable(attachedDatabase, alias);
  }
}

class RecurringTagRow extends DataClass implements Insertable<RecurringTagRow> {
  final String recurringId;
  final String tagId;
  const RecurringTagRow({required this.recurringId, required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['recurring_id'] = Variable<String>(recurringId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  RecurringTagsCompanion toCompanion(bool nullToAbsent) {
    return RecurringTagsCompanion(
      recurringId: Value(recurringId),
      tagId: Value(tagId),
    );
  }

  factory RecurringTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringTagRow(
      recurringId: serializer.fromJson<String>(json['recurringId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recurringId': serializer.toJson<String>(recurringId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  RecurringTagRow copyWith({String? recurringId, String? tagId}) =>
      RecurringTagRow(
        recurringId: recurringId ?? this.recurringId,
        tagId: tagId ?? this.tagId,
      );
  RecurringTagRow copyWithCompanion(RecurringTagsCompanion data) {
    return RecurringTagRow(
      recurringId: data.recurringId.present
          ? data.recurringId.value
          : this.recurringId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringTagRow(')
          ..write('recurringId: $recurringId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(recurringId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringTagRow &&
          other.recurringId == this.recurringId &&
          other.tagId == this.tagId);
}

class RecurringTagsCompanion extends UpdateCompanion<RecurringTagRow> {
  final Value<String> recurringId;
  final Value<String> tagId;
  final Value<int> rowid;
  const RecurringTagsCompanion({
    this.recurringId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringTagsCompanion.insert({
    required String recurringId,
    required String tagId,
    this.rowid = const Value.absent(),
  }) : recurringId = Value(recurringId),
       tagId = Value(tagId);
  static Insertable<RecurringTagRow> custom({
    Expression<String>? recurringId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (recurringId != null) 'recurring_id': recurringId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringTagsCompanion copyWith({
    Value<String>? recurringId,
    Value<String>? tagId,
    Value<int>? rowid,
  }) {
    return RecurringTagsCompanion(
      recurringId: recurringId ?? this.recurringId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recurringId.present) {
      map['recurring_id'] = Variable<String>(recurringId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringTagsCompanion(')
          ..write('recurringId: $recurringId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExchangeRatesTable extends ExchangeRates
    with TableInfo<$ExchangeRatesTable, ExchangeRateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExchangeRatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseMeta = const VerificationMeta('base');
  @override
  late final GeneratedColumn<String> base = GeneratedColumn<String>(
    'base',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typedMeta = const VerificationMeta('typed');
  @override
  late final GeneratedColumn<double> typed = GeneratedColumn<double>(
    'typed',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typedAtMeta = const VerificationMeta(
    'typedAt',
  );
  @override
  late final GeneratedColumn<DateTime> typedAt = GeneratedColumn<DateTime>(
    'typed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _liveMeta = const VerificationMeta('live');
  @override
  late final GeneratedColumn<double> live = GeneratedColumn<double>(
    'live',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _liveDateMeta = const VerificationMeta(
    'liveDate',
  );
  @override
  late final GeneratedColumn<String> liveDate = GeneratedColumn<String>(
    'live_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _askedAtMeta = const VerificationMeta(
    'askedAt',
  );
  @override
  late final GeneratedColumn<DateTime> askedAt = GeneratedColumn<DateTime>(
    'asked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RateUnit, String> unit =
      GeneratedColumn<String>(
        'unit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('one'),
      ).withConverter<RateUnit>($ExchangeRatesTable.$converterunit);
  static const VerificationMeta _ownOnlyMeta = const VerificationMeta(
    'ownOnly',
  );
  @override
  late final GeneratedColumn<bool> ownOnly = GeneratedColumn<bool>(
    'own_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("own_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    currency,
    base,
    typed,
    typedAt,
    live,
    liveDate,
    fetchedAt,
    askedAt,
    address,
    path,
    unit,
    ownOnly,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exchange_rates';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExchangeRateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('base')) {
      context.handle(
        _baseMeta,
        base.isAcceptableOrUnknown(data['base']!, _baseMeta),
      );
    } else if (isInserting) {
      context.missing(_baseMeta);
    }
    if (data.containsKey('typed')) {
      context.handle(
        _typedMeta,
        typed.isAcceptableOrUnknown(data['typed']!, _typedMeta),
      );
    }
    if (data.containsKey('typed_at')) {
      context.handle(
        _typedAtMeta,
        typedAt.isAcceptableOrUnknown(data['typed_at']!, _typedAtMeta),
      );
    }
    if (data.containsKey('live')) {
      context.handle(
        _liveMeta,
        live.isAcceptableOrUnknown(data['live']!, _liveMeta),
      );
    }
    if (data.containsKey('live_date')) {
      context.handle(
        _liveDateMeta,
        liveDate.isAcceptableOrUnknown(data['live_date']!, _liveDateMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    }
    if (data.containsKey('asked_at')) {
      context.handle(
        _askedAtMeta,
        askedAt.isAcceptableOrUnknown(data['asked_at']!, _askedAtMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('own_only')) {
      context.handle(
        _ownOnlyMeta,
        ownOnly.isAcceptableOrUnknown(data['own_only']!, _ownOnlyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {currency, base};
  @override
  ExchangeRateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExchangeRateRow(
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      base: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base'],
      )!,
      typed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}typed'],
      ),
      typedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}typed_at'],
      ),
      live: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}live'],
      ),
      liveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}live_date'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      ),
      askedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}asked_at'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      unit: $ExchangeRatesTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}unit'],
        )!,
      ),
      ownOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}own_only'],
      )!,
    );
  }

  @override
  $ExchangeRatesTable createAlias(String alias) {
    return $ExchangeRatesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RateUnit, String, String> $converterunit =
      const EnumNameConverter<RateUnit>(RateUnit.values);
}

class ExchangeRateRow extends DataClass implements Insertable<ExchangeRateRow> {
  final String currency;
  final String base;

  /// The one that the person typed.
  final double? typed;
  final DateTime? typedAt;

  /// The one that was looked up last, with its day as `2026-12-28`.
  final double? live;
  final String? liveDate;
  final DateTime? fetchedAt;

  /// When a site last answered, also when the answer was of no use.
  final DateTime? askedAt;

  /// The address of the person's bank, and where the rate is in its answer.
  /// See [FoundRate.path].
  final String? address;
  final String? path;

  /// What the bank's number is for. Added in version 5.
  final RateUnit unit;

  /// Whether only the person's own rate is used, and nothing is looked up.
  /// Added in version 5.
  final bool ownOnly;
  const ExchangeRateRow({
    required this.currency,
    required this.base,
    this.typed,
    this.typedAt,
    this.live,
    this.liveDate,
    this.fetchedAt,
    this.askedAt,
    this.address,
    this.path,
    required this.unit,
    required this.ownOnly,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['currency'] = Variable<String>(currency);
    map['base'] = Variable<String>(base);
    if (!nullToAbsent || typed != null) {
      map['typed'] = Variable<double>(typed);
    }
    if (!nullToAbsent || typedAt != null) {
      map['typed_at'] = Variable<DateTime>(typedAt);
    }
    if (!nullToAbsent || live != null) {
      map['live'] = Variable<double>(live);
    }
    if (!nullToAbsent || liveDate != null) {
      map['live_date'] = Variable<String>(liveDate);
    }
    if (!nullToAbsent || fetchedAt != null) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt);
    }
    if (!nullToAbsent || askedAt != null) {
      map['asked_at'] = Variable<DateTime>(askedAt);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    {
      map['unit'] = Variable<String>(
        $ExchangeRatesTable.$converterunit.toSql(unit),
      );
    }
    map['own_only'] = Variable<bool>(ownOnly);
    return map;
  }

  ExchangeRatesCompanion toCompanion(bool nullToAbsent) {
    return ExchangeRatesCompanion(
      currency: Value(currency),
      base: Value(base),
      typed: typed == null && nullToAbsent
          ? const Value.absent()
          : Value(typed),
      typedAt: typedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(typedAt),
      live: live == null && nullToAbsent ? const Value.absent() : Value(live),
      liveDate: liveDate == null && nullToAbsent
          ? const Value.absent()
          : Value(liveDate),
      fetchedAt: fetchedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(fetchedAt),
      askedAt: askedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(askedAt),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      unit: Value(unit),
      ownOnly: Value(ownOnly),
    );
  }

  factory ExchangeRateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExchangeRateRow(
      currency: serializer.fromJson<String>(json['currency']),
      base: serializer.fromJson<String>(json['base']),
      typed: serializer.fromJson<double?>(json['typed']),
      typedAt: serializer.fromJson<DateTime?>(json['typedAt']),
      live: serializer.fromJson<double?>(json['live']),
      liveDate: serializer.fromJson<String?>(json['liveDate']),
      fetchedAt: serializer.fromJson<DateTime?>(json['fetchedAt']),
      askedAt: serializer.fromJson<DateTime?>(json['askedAt']),
      address: serializer.fromJson<String?>(json['address']),
      path: serializer.fromJson<String?>(json['path']),
      unit: $ExchangeRatesTable.$converterunit.fromJson(
        serializer.fromJson<String>(json['unit']),
      ),
      ownOnly: serializer.fromJson<bool>(json['ownOnly']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'currency': serializer.toJson<String>(currency),
      'base': serializer.toJson<String>(base),
      'typed': serializer.toJson<double?>(typed),
      'typedAt': serializer.toJson<DateTime?>(typedAt),
      'live': serializer.toJson<double?>(live),
      'liveDate': serializer.toJson<String?>(liveDate),
      'fetchedAt': serializer.toJson<DateTime?>(fetchedAt),
      'askedAt': serializer.toJson<DateTime?>(askedAt),
      'address': serializer.toJson<String?>(address),
      'path': serializer.toJson<String?>(path),
      'unit': serializer.toJson<String>(
        $ExchangeRatesTable.$converterunit.toJson(unit),
      ),
      'ownOnly': serializer.toJson<bool>(ownOnly),
    };
  }

  ExchangeRateRow copyWith({
    String? currency,
    String? base,
    Value<double?> typed = const Value.absent(),
    Value<DateTime?> typedAt = const Value.absent(),
    Value<double?> live = const Value.absent(),
    Value<String?> liveDate = const Value.absent(),
    Value<DateTime?> fetchedAt = const Value.absent(),
    Value<DateTime?> askedAt = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<String?> path = const Value.absent(),
    RateUnit? unit,
    bool? ownOnly,
  }) => ExchangeRateRow(
    currency: currency ?? this.currency,
    base: base ?? this.base,
    typed: typed.present ? typed.value : this.typed,
    typedAt: typedAt.present ? typedAt.value : this.typedAt,
    live: live.present ? live.value : this.live,
    liveDate: liveDate.present ? liveDate.value : this.liveDate,
    fetchedAt: fetchedAt.present ? fetchedAt.value : this.fetchedAt,
    askedAt: askedAt.present ? askedAt.value : this.askedAt,
    address: address.present ? address.value : this.address,
    path: path.present ? path.value : this.path,
    unit: unit ?? this.unit,
    ownOnly: ownOnly ?? this.ownOnly,
  );
  ExchangeRateRow copyWithCompanion(ExchangeRatesCompanion data) {
    return ExchangeRateRow(
      currency: data.currency.present ? data.currency.value : this.currency,
      base: data.base.present ? data.base.value : this.base,
      typed: data.typed.present ? data.typed.value : this.typed,
      typedAt: data.typedAt.present ? data.typedAt.value : this.typedAt,
      live: data.live.present ? data.live.value : this.live,
      liveDate: data.liveDate.present ? data.liveDate.value : this.liveDate,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      askedAt: data.askedAt.present ? data.askedAt.value : this.askedAt,
      address: data.address.present ? data.address.value : this.address,
      path: data.path.present ? data.path.value : this.path,
      unit: data.unit.present ? data.unit.value : this.unit,
      ownOnly: data.ownOnly.present ? data.ownOnly.value : this.ownOnly,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExchangeRateRow(')
          ..write('currency: $currency, ')
          ..write('base: $base, ')
          ..write('typed: $typed, ')
          ..write('typedAt: $typedAt, ')
          ..write('live: $live, ')
          ..write('liveDate: $liveDate, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('askedAt: $askedAt, ')
          ..write('address: $address, ')
          ..write('path: $path, ')
          ..write('unit: $unit, ')
          ..write('ownOnly: $ownOnly')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    currency,
    base,
    typed,
    typedAt,
    live,
    liveDate,
    fetchedAt,
    askedAt,
    address,
    path,
    unit,
    ownOnly,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExchangeRateRow &&
          other.currency == this.currency &&
          other.base == this.base &&
          other.typed == this.typed &&
          other.typedAt == this.typedAt &&
          other.live == this.live &&
          other.liveDate == this.liveDate &&
          other.fetchedAt == this.fetchedAt &&
          other.askedAt == this.askedAt &&
          other.address == this.address &&
          other.path == this.path &&
          other.unit == this.unit &&
          other.ownOnly == this.ownOnly);
}

class ExchangeRatesCompanion extends UpdateCompanion<ExchangeRateRow> {
  final Value<String> currency;
  final Value<String> base;
  final Value<double?> typed;
  final Value<DateTime?> typedAt;
  final Value<double?> live;
  final Value<String?> liveDate;
  final Value<DateTime?> fetchedAt;
  final Value<DateTime?> askedAt;
  final Value<String?> address;
  final Value<String?> path;
  final Value<RateUnit> unit;
  final Value<bool> ownOnly;
  final Value<int> rowid;
  const ExchangeRatesCompanion({
    this.currency = const Value.absent(),
    this.base = const Value.absent(),
    this.typed = const Value.absent(),
    this.typedAt = const Value.absent(),
    this.live = const Value.absent(),
    this.liveDate = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.askedAt = const Value.absent(),
    this.address = const Value.absent(),
    this.path = const Value.absent(),
    this.unit = const Value.absent(),
    this.ownOnly = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExchangeRatesCompanion.insert({
    required String currency,
    required String base,
    this.typed = const Value.absent(),
    this.typedAt = const Value.absent(),
    this.live = const Value.absent(),
    this.liveDate = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.askedAt = const Value.absent(),
    this.address = const Value.absent(),
    this.path = const Value.absent(),
    this.unit = const Value.absent(),
    this.ownOnly = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : currency = Value(currency),
       base = Value(base);
  static Insertable<ExchangeRateRow> custom({
    Expression<String>? currency,
    Expression<String>? base,
    Expression<double>? typed,
    Expression<DateTime>? typedAt,
    Expression<double>? live,
    Expression<String>? liveDate,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? askedAt,
    Expression<String>? address,
    Expression<String>? path,
    Expression<String>? unit,
    Expression<bool>? ownOnly,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (currency != null) 'currency': currency,
      if (base != null) 'base': base,
      if (typed != null) 'typed': typed,
      if (typedAt != null) 'typed_at': typedAt,
      if (live != null) 'live': live,
      if (liveDate != null) 'live_date': liveDate,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (askedAt != null) 'asked_at': askedAt,
      if (address != null) 'address': address,
      if (path != null) 'path': path,
      if (unit != null) 'unit': unit,
      if (ownOnly != null) 'own_only': ownOnly,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExchangeRatesCompanion copyWith({
    Value<String>? currency,
    Value<String>? base,
    Value<double?>? typed,
    Value<DateTime?>? typedAt,
    Value<double?>? live,
    Value<String?>? liveDate,
    Value<DateTime?>? fetchedAt,
    Value<DateTime?>? askedAt,
    Value<String?>? address,
    Value<String?>? path,
    Value<RateUnit>? unit,
    Value<bool>? ownOnly,
    Value<int>? rowid,
  }) {
    return ExchangeRatesCompanion(
      currency: currency ?? this.currency,
      base: base ?? this.base,
      typed: typed ?? this.typed,
      typedAt: typedAt ?? this.typedAt,
      live: live ?? this.live,
      liveDate: liveDate ?? this.liveDate,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      askedAt: askedAt ?? this.askedAt,
      address: address ?? this.address,
      path: path ?? this.path,
      unit: unit ?? this.unit,
      ownOnly: ownOnly ?? this.ownOnly,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (base.present) {
      map['base'] = Variable<String>(base.value);
    }
    if (typed.present) {
      map['typed'] = Variable<double>(typed.value);
    }
    if (typedAt.present) {
      map['typed_at'] = Variable<DateTime>(typedAt.value);
    }
    if (live.present) {
      map['live'] = Variable<double>(live.value);
    }
    if (liveDate.present) {
      map['live_date'] = Variable<String>(liveDate.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (askedAt.present) {
      map['asked_at'] = Variable<DateTime>(askedAt.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(
        $ExchangeRatesTable.$converterunit.toSql(unit.value),
      );
    }
    if (ownOnly.present) {
      map['own_only'] = Variable<bool>(ownOnly.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExchangeRatesCompanion(')
          ..write('currency: $currency, ')
          ..write('base: $base, ')
          ..write('typed: $typed, ')
          ..write('typedAt: $typedAt, ')
          ..write('live: $live, ')
          ..write('liveDate: $liveDate, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('askedAt: $askedAt, ')
          ..write('address: $address, ')
          ..write('path: $path, ')
          ..write('unit: $unit, ')
          ..write('ownOnly: $ownOnly, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KeptCopiesTable extends KeptCopies
    with TableInfo<$KeptCopiesTable, KeptCopyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeptCopiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _madeAtMeta = const VerificationMeta('madeAt');
  @override
  late final GeneratedColumn<DateTime> madeAt = GeneratedColumn<DateTime>(
    'made_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordsMeta = const VerificationMeta(
    'records',
  );
  @override
  late final GeneratedColumn<int> records = GeneratedColumn<int>(
    'records',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, reason, madeAt, records, content];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kept_copies';
  @override
  VerificationContext validateIntegrity(
    Insertable<KeptCopyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('made_at')) {
      context.handle(
        _madeAtMeta,
        madeAt.isAcceptableOrUnknown(data['made_at']!, _madeAtMeta),
      );
    } else if (isInserting) {
      context.missing(_madeAtMeta);
    }
    if (data.containsKey('records')) {
      context.handle(
        _recordsMeta,
        records.isAcceptableOrUnknown(data['records']!, _recordsMeta),
      );
    } else if (isInserting) {
      context.missing(_recordsMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KeptCopyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeptCopyRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      madeAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}made_at'],
      )!,
      records: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}records'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
    );
  }

  @override
  $KeptCopiesTable createAlias(String alias) {
    return $KeptCopiesTable(attachedDatabase, alias);
  }
}

class KeptCopyRow extends DataClass implements Insertable<KeptCopyRow> {
  final String id;

  /// `restore` or `import`.
  final String reason;
  final DateTime madeAt;
  final int records;

  /// The same text as in a backup file.
  final String content;
  const KeptCopyRow({
    required this.id,
    required this.reason,
    required this.madeAt,
    required this.records,
    required this.content,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['reason'] = Variable<String>(reason);
    map['made_at'] = Variable<DateTime>(madeAt);
    map['records'] = Variable<int>(records);
    map['content'] = Variable<String>(content);
    return map;
  }

  KeptCopiesCompanion toCompanion(bool nullToAbsent) {
    return KeptCopiesCompanion(
      id: Value(id),
      reason: Value(reason),
      madeAt: Value(madeAt),
      records: Value(records),
      content: Value(content),
    );
  }

  factory KeptCopyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeptCopyRow(
      id: serializer.fromJson<String>(json['id']),
      reason: serializer.fromJson<String>(json['reason']),
      madeAt: serializer.fromJson<DateTime>(json['madeAt']),
      records: serializer.fromJson<int>(json['records']),
      content: serializer.fromJson<String>(json['content']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reason': serializer.toJson<String>(reason),
      'madeAt': serializer.toJson<DateTime>(madeAt),
      'records': serializer.toJson<int>(records),
      'content': serializer.toJson<String>(content),
    };
  }

  KeptCopyRow copyWith({
    String? id,
    String? reason,
    DateTime? madeAt,
    int? records,
    String? content,
  }) => KeptCopyRow(
    id: id ?? this.id,
    reason: reason ?? this.reason,
    madeAt: madeAt ?? this.madeAt,
    records: records ?? this.records,
    content: content ?? this.content,
  );
  KeptCopyRow copyWithCompanion(KeptCopiesCompanion data) {
    return KeptCopyRow(
      id: data.id.present ? data.id.value : this.id,
      reason: data.reason.present ? data.reason.value : this.reason,
      madeAt: data.madeAt.present ? data.madeAt.value : this.madeAt,
      records: data.records.present ? data.records.value : this.records,
      content: data.content.present ? data.content.value : this.content,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeptCopyRow(')
          ..write('id: $id, ')
          ..write('reason: $reason, ')
          ..write('madeAt: $madeAt, ')
          ..write('records: $records, ')
          ..write('content: $content')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, reason, madeAt, records, content);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeptCopyRow &&
          other.id == this.id &&
          other.reason == this.reason &&
          other.madeAt == this.madeAt &&
          other.records == this.records &&
          other.content == this.content);
}

class KeptCopiesCompanion extends UpdateCompanion<KeptCopyRow> {
  final Value<String> id;
  final Value<String> reason;
  final Value<DateTime> madeAt;
  final Value<int> records;
  final Value<String> content;
  final Value<int> rowid;
  const KeptCopiesCompanion({
    this.id = const Value.absent(),
    this.reason = const Value.absent(),
    this.madeAt = const Value.absent(),
    this.records = const Value.absent(),
    this.content = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeptCopiesCompanion.insert({
    required String id,
    required String reason,
    required DateTime madeAt,
    required int records,
    required String content,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       reason = Value(reason),
       madeAt = Value(madeAt),
       records = Value(records),
       content = Value(content);
  static Insertable<KeptCopyRow> custom({
    Expression<String>? id,
    Expression<String>? reason,
    Expression<DateTime>? madeAt,
    Expression<int>? records,
    Expression<String>? content,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reason != null) 'reason': reason,
      if (madeAt != null) 'made_at': madeAt,
      if (records != null) 'records': records,
      if (content != null) 'content': content,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeptCopiesCompanion copyWith({
    Value<String>? id,
    Value<String>? reason,
    Value<DateTime>? madeAt,
    Value<int>? records,
    Value<String>? content,
    Value<int>? rowid,
  }) {
    return KeptCopiesCompanion(
      id: id ?? this.id,
      reason: reason ?? this.reason,
      madeAt: madeAt ?? this.madeAt,
      records: records ?? this.records,
      content: content ?? this.content,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (madeAt.present) {
      map['made_at'] = Variable<DateTime>(madeAt.value);
    }
    if (records.present) {
      map['records'] = Variable<int>(records.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeptCopiesCompanion(')
          ..write('id: $id, ')
          ..write('reason: $reason, ')
          ..write('madeAt: $madeAt, ')
          ..write('records: $records, ')
          ..write('content: $content, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $EntriesTable entries = $EntriesTable(this);
  late final $EntryTagsTable entryTags = $EntryTagsTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $BudgetCategoriesTable budgetCategories = $BudgetCategoriesTable(
    this,
  );
  late final $RecurringItemsTable recurringItems = $RecurringItemsTable(this);
  late final $RecurringTagsTable recurringTags = $RecurringTagsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $ExchangeRatesTable exchangeRates = $ExchangeRatesTable(this);
  late final $KeptCopiesTable keptCopies = $KeptCopiesTable(this);
  late final Index entriesLocalTime = Index(
    'entries_local_time',
    'CREATE INDEX entries_local_time ON entries (local_time)',
  );
  late final Index keptCopiesMadeAt = Index(
    'kept_copies_made_at',
    'CREATE INDEX kept_copies_made_at ON kept_copies (made_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    categories,
    tags,
    entries,
    entryTags,
    budgets,
    budgetCategories,
    recurringItems,
    recurringTags,
    settings,
    exchangeRates,
    keptCopies,
    entriesLocalTime,
    keptCopiesMadeAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('entry_tags', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tags',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('entry_tags', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'budgets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('budget_categories', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'categories',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('budget_categories', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'recurring_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('recurring_tags', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tags',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('recurring_tags', kind: UpdateKind.delete)],
    ),
  ]);
}
