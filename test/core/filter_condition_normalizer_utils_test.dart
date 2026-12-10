import 'package:flutter_artist/flutter_artist.dart';
import 'package:flutter_artist/src/core/error/filter_register/_filter_model_register_error.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lightweight mock option item used exclusively for unit testing filter
/// condition normalization inside the core library.
class _TestOptionItem {
  final int? id;
  final String name;

  const _TestOptionItem({
    required this.id,
    required this.name,
  });
}

/// Pure-Dart mock range object used to test [PlainFilterCriterionDef.range]
/// without importing Flutter UI libraries.
class _TestDateRange {
  final DateTime start;
  final DateTime end;

  const _TestDateRange({
    required this.start,
    required this.end,
  });
}

void main() {
  late PlainFilterCriterionDef<String> searchTextDef;
  late ManagedOptFilterCriterionDef<_TestOptionItem> categoryDef;
  late PlainFilterCriterionDef<_TestDateRange> birthdayRangeDef;
  late PlainFilterCriterionDef<String> tagsMultiDef;
  late PlainFilterCriterionDef<DateTime> holidaysMultiDef;

  setUp(() {
    searchTextDef = PlainFilterCriterionDef<String>(
      criterionBaseName: 'searchText',
    );
    categoryDef = ManagedOptFilterCriterionDef<_TestOptionItem>.singleSelection(
      criterionBaseName: 'category',
      fieldName: 'categoryId',
      toFieldValue: (_TestOptionItem? raw) => SimpleVal.ofInt(raw?.id),
    );
    birthdayRangeDef = PlainFilterCriterionDef<_TestDateRange>.range(
      criterionBaseName: 'birthday',
      fieldName: 'birthday',
      toRangeFieldValue: (_TestDateRange? range) {
        if (range == null) {
          return null;
        }
        return SimpleRangeVal.ofString(
          start: range.start.toIso8601String(),
          end: range.end.toIso8601String(),
        );
      },
    );
    tagsMultiDef = PlainFilterCriterionDef<String>.multi(
      criterionBaseName: 'tags',
      fieldName: 'tagCode',
    );
    holidaysMultiDef = PlainFilterCriterionDef<DateTime>.multi(
      criterionBaseName: 'holidays',
      fieldName: 'holidayDate',
      toFieldValue: (DateTime? date) =>
          SimpleVal.ofString(date?.toIso8601String()),
    );
  });

  group('FilterConditionNormalizerUtils', () {
    test('1. Omit empty leaves and unwrap redundant OR/AND wrappers', () {
      final root = FilterConditionGroupVal(
        groupName: '#ROOT-GROUP',
        connector: FilterConnector.and,
        conditions: [
          FilterConditionVal(
            criterionName: 'searchText',
            criterionDef: searchTextDef,
            operator: FilterOperator.containsIgnoreCase,
            value: '',
            emptyPolicy: EmptyConditionPolicy.omit,
          ),
          FilterConditionGroupVal(
            groupName: 'G2',
            connector: FilterConnector.or,
            conditions: [
              FilterConditionVal(
                criterionName: 'category',
                criterionDef: categoryDef,
                operator: FilterOperator.equalTo,
                value: null,
                emptyPolicy: EmptyConditionPolicy.omit,
              ),
              FilterConditionVal(
                criterionName: 'category',
                criterionDef: categoryDef,
                operator: FilterOperator.equalTo,
                value: const _TestOptionItem(id: 2, name: 'Electronics'),
                emptyPolicy: EmptyConditionPolicy.omit,
              ),
            ],
          ),
        ],
      );

      final result = FilterConditionNormalizerUtils.normalize(
        rootGroup: root,
        throwIfError: true,
      );

      expect(result.isContradiction, isFalse);
      expect(result.isUnfiltered, isFalse);
      expect(result.mapData, {
        'field': 'categoryId',
        'operator': 'equalTo',
        'value': 2,
      });
    });

    test('2. All omitted collapses root to empty unfiltered map', () {
      final root = FilterConditionGroupVal(
        groupName: '#ROOT-GROUP',
        connector: FilterConnector.and,
        conditions: [
          FilterConditionVal(
            criterionName: 'searchText',
            criterionDef: searchTextDef,
            operator: FilterOperator.containsIgnoreCase,
            value: null,
          ),
          FilterConditionVal(
            criterionName: 'category',
            criterionDef: categoryDef,
            operator: FilterOperator.equalTo,
            value: null,
          ),
        ],
      );

      final result = FilterConditionNormalizerUtils.normalize(
        rootGroup: root,
        throwIfError: true,
      );

      expect(result.isUnfiltered, isTrue);
      expect(result.isContradiction, isFalse);
      expect(result.mapData, isEmpty);
    });

    test('3A. asIsNull rewrites empty condition into unary isNull operator',
        () {
      final root = FilterConditionGroupVal(
        groupName: '#ROOT-GROUP',
        connector: FilterConnector.and,
        conditions: [
          FilterConditionVal(
            criterionName: 'searchText',
            criterionDef: searchTextDef,
            operator: FilterOperator.containsIgnoreCase,
            value: null,
            emptyPolicy: EmptyConditionPolicy.omit,
          ),
          FilterConditionGroupVal(
            groupName: 'G2',
            connector: FilterConnector.or,
            conditions: [
              FilterConditionVal(
                criterionName: 'category',
                criterionDef: categoryDef,
                operator: FilterOperator.equalTo,
                value: const _TestOptionItem(id: 1, name: 'Books'),
              ),
              FilterConditionVal(
                criterionName: 'category',
                criterionDef: categoryDef,
                operator: FilterOperator.equalTo,
                value: null,
                emptyPolicy: EmptyConditionPolicy.asIsNull,
              ),
            ],
          ),
        ],
      );

      final result = FilterConditionNormalizerUtils.normalize(
        rootGroup: root,
        throwIfError: true,
      );

      expect(result.mapData, {
        'connector': 'OR',
        'conditions': [
          {'field': 'categoryId', 'operator': 'equalTo', 'value': 1},
          {'field': 'categoryId', 'operator': 'isNull'},
        ],
      });
    });

    test(
      '3B. asIsEmptyOrNull rewrites empty condition into unary isEmptyOrNull operator',
      () {
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'searchText',
              criterionDef: searchTextDef,
              operator: FilterOperator.containsIgnoreCase,
              value: '',
              emptyPolicy: EmptyConditionPolicy.asIsEmptyOrNull,
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.isUnfiltered, isFalse);
        expect(result.isContradiction, isFalse);
        expect(result.mapData, {
          'field': 'searchText',
          'operator': 'isEmptyOrNull',
        });
      },
    );

    test('4. alwaysFalse inside AND collapses entire tree to contradiction',
        () {
      final root = FilterConditionGroupVal(
        groupName: '#ROOT-GROUP',
        connector: FilterConnector.and,
        conditions: [
          FilterConditionVal(
            criterionName: 'searchText',
            criterionDef: searchTextDef,
            operator: FilterOperator.containsIgnoreCase,
            value: null,
            emptyPolicy: EmptyConditionPolicy.alwaysFalse,
          ),
          FilterConditionVal(
            criterionName: 'category',
            criterionDef: categoryDef,
            operator: FilterOperator.equalTo,
            value: const _TestOptionItem(id: 1, name: 'Books'),
          ),
        ],
      );

      final result = FilterConditionNormalizerUtils.normalize(
        rootGroup: root,
        throwIfError: true,
      );

      expect(result.isContradiction, isTrue);
      expect(result.isUnfiltered, isFalse);
      expect(result.mapData, {'operator': 'contradiction'});
    });

    test(
      '5. alwaysTrue inside OR collapses OR group to TRUE and simplifies parent AND',
      () {
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'searchText',
              criterionDef: searchTextDef,
              operator: FilterOperator.containsIgnoreCase,
              value: 'Flutter',
            ),
            FilterConditionGroupVal(
              groupName: 'G2',
              connector: FilterConnector.or,
              conditions: [
                FilterConditionVal(
                  criterionName: 'category',
                  criterionDef: categoryDef,
                  operator: FilterOperator.equalTo,
                  value: const _TestOptionItem(id: 1, name: 'Books'),
                ),
                FilterConditionVal(
                  criterionName: 'category',
                  criterionDef: categoryDef,
                  operator: FilterOperator.equalTo,
                  value: null,
                  emptyPolicy: EmptyConditionPolicy.alwaysTrue,
                ),
              ],
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.isUnfiltered, isFalse);
        expect(result.mapData, {
          'field': 'searchText',
          'operator': 'containsIgnoreCase',
          'value': 'Flutter',
        });
      },
    );

    test(
      '6. Sentinel object converting to null fieldValue still triggers emptyPolicy',
      () {
        const sentinelAllCategory = _TestOptionItem(
          id: null,
          name: 'All Categories',
        );
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'category',
              criterionDef: categoryDef,
              operator: FilterOperator.equalTo,
              value: sentinelAllCategory,
              emptyPolicy: EmptyConditionPolicy.omit,
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.isUnfiltered, isTrue);
        expect(result.mapData, isEmpty);
      },
    );

    test(
      '7A. forbid policy throws FilterConditionEmptyForbiddenError when throwIfError is true',
      () {
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'searchText',
              criterionDef: searchTextDef,
              operator: FilterOperator.equalTo,
              value: null,
              emptyPolicy: EmptyConditionPolicy.forbid,
            ),
          ],
        );

        expect(
          () => FilterConditionNormalizerUtils.normalize(
            rootGroup: root,
            throwIfError: true,
          ),
          throwsA(isA<FilterConditionEmptyForbiddenError>()),
        );
      },
    );

    test(
      '7B. forbid policy records diagnostic error map without throwing when throwIfError is false',
      () {
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'searchText',
              criterionDef: searchTextDef,
              operator: FilterOperator.equalTo,
              value: null,
              emptyPolicy: EmptyConditionPolicy.forbid,
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: false,
        );

        expect(result.isContradiction, isFalse);
        expect(result.isUnfiltered, isFalse);
        expect(result.mapData['field'], 'searchText');
        expect(result.mapData['value'], isNull);
        expect(result.mapData['error'], isNotNull);
        expect(
          result.traces.any((t) => t.action == 'FORBID_EMPTY_ERROR'),
          isTrue,
        );
      },
    );

    test(
      '8. treatEmptyAsNull: false preserves empty string for binary string operators',
      () {
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'searchText',
              criterionDef: searchTextDef,
              operator: FilterOperator.equalTo,
              value: '',
              emptyPolicy: EmptyConditionPolicy.omit,
              treatEmptyAsNull: false,
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.isUnfiltered, isFalse);
        expect(result.mapData, {
          'field': 'searchText',
          'operator': 'equalTo',
          'value': '',
        });
      },
    );

    test(
      '9. Static startup guard rejects non-omit emptyPolicy on unary operator',
      () {
        expect(
          () => FilterConditionDef.simple(
            tildeCriterionName: 'category~',
            operator: FilterOperator.isNull,
            emptyPolicy: EmptyConditionPolicy.asIsNull,
          ),
          throwsA(isA<FilterConditionInvalidEmptyPolicyError>()),
        );
      },
    );

    test(
      '10. Static startup guard rejects treatEmptyAsNull: false on collection and range operators',
      () {
        expect(
          () => FilterConditionDef.simple(
            tildeCriterionName: 'tags~',
            operator: FilterOperator.inCollection,
            treatEmptyAsNull: false,
          ),
          throwsA(isA<FilterConditionInvalidEmptyPolicyError>()),
        );
        expect(
          () => FilterConditionDef.simple(
            tildeCriterionName: 'birthday~',
            operator: FilterOperator.between,
            treatEmptyAsNull: false,
          ),
          throwsA(isA<FilterConditionInvalidEmptyPolicyError>()),
        );
      },
    );

    test(
      '11. Range criterion (_TestDateRange) serializes to 2-element array with between',
      () {
        final DateTime start = DateTime(2026, 1, 1);
        final DateTime end = DateTime(2026, 12, 31);
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'birthday',
              criterionDef: birthdayRangeDef,
              operator: FilterOperator.between,
              value: _TestDateRange(start: start, end: end),
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.isUnfiltered, isFalse);
        expect(result.mapData, {
          'field': 'birthday',
          'operator': 'between',
          'value': [start.toIso8601String(), end.toIso8601String()],
        });
      },
    );

    test(
      '12. Half-null SimpleRangeVal throws FilterConditionInvalidRangeValueError',
      () {
        final halfNullRangeDef = PlainFilterCriterionDef<String>.range(
          criterionBaseName: 'customRange',
          fieldName: 'customRange',
          toRangeFieldValue: (_) => SimpleRangeVal.ofString(
            start: '2026-01-01',
            end: null,
          ),
        );

        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'customRange',
              criterionDef: halfNullRangeDef,
              operator: FilterOperator.between,
              value: 'partial',
            ),
          ],
        );

        expect(
          () => FilterConditionNormalizerUtils.normalize(
            rootGroup: root,
            throwIfError: true,
          ),
          throwsA(isA<FilterConditionInvalidRangeValueError>()),
        );
      },
    );

    test(
      '13. Multi plain criteria (primitive List<String> and complex List<DateTime>) serialize with inCollection',
      () {
        final DateTime d1 = DateTime(2026, 1, 1);
        final DateTime d2 = DateTime(2026, 5, 1);
        final root = FilterConditionGroupVal(
          groupName: '#ROOT-GROUP',
          connector: FilterConnector.and,
          conditions: [
            FilterConditionVal(
              criterionName: 'tags',
              criterionDef: tagsMultiDef,
              operator: FilterOperator.inCollection,
              value: <String>['rock', 'pop'],
            ),
            FilterConditionVal(
              criterionName: 'holidays',
              criterionDef: holidaysMultiDef,
              operator: FilterOperator.inCollection,
              value: <DateTime>[d1, d2],
            ),
          ],
        );

        final result = FilterConditionNormalizerUtils.normalize(
          rootGroup: root,
          throwIfError: true,
        );

        expect(result.mapData, {
          'connector': 'AND',
          'conditions': [
            {
              'field': 'tagCode',
              'operator': 'in',
              'value': ['rock', 'pop'],
            },
            {
              'field': 'holidayDate',
              'operator': 'in',
              'value': [d1.toIso8601String(), d2.toIso8601String()],
            },
          ],
        });
      },
    );

    test(
      '14. FilterModelStructure rejects incompatible operator and criterion cardinality at startup',
      () {
        expect(
          () => FilterModelStructure(
            criteriaStructure: FilterCriteriaStructure(
              plainCriterionDefs: [searchTextDef],
            ),
            conditionStructure: FilterConditionStructure(
              connector: FilterConnector.and,
              conditionDefs: [
                FilterConditionDef.simple(
                  tildeCriterionName: 'searchText~',
                  operator: FilterOperator.between,
                ),
              ],
            ),
          ),
          throwsA(isA<FilterConditionInvalidOperatorError>()),
        );

        expect(
          () => FilterModelStructure(
            criteriaStructure: FilterCriteriaStructure(
              plainCriterionDefs: [birthdayRangeDef],
            ),
            conditionStructure: FilterConditionStructure(
              connector: FilterConnector.and,
              conditionDefs: [
                FilterConditionDef.simple(
                  tildeCriterionName: 'birthday~',
                  operator: FilterOperator.equalTo,
                ),
              ],
            ),
          ),
          throwsA(isA<FilterConditionInvalidOperatorError>()),
        );
      },
    );
  });
}
