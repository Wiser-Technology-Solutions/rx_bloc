import 'package:flutter_rx_bloc/flutter_rx_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rx_bloc/rx_bloc.dart';
import 'package:rx_bloc_list/rx_bloc_list.dart';
import 'package:rxdart/rxdart.dart';

void main() {
  late _TestBloc bloc;

  setUp(() => bloc = _TestBloc());

  tearDown(() => bloc.dispose());

  group('RxPaginatedBuilder builds', () {
    testWidgets('loading while the state has no data', (tester) async {
      await tester.pumpWidget(_app(_builder(bloc: bloc)));
      await tester.pump();

      expect(find.text(_loadingNoData), findsOneWidget);
    });

    testWidgets('loading on the initial page load', (tester) async {
      bloc.paginatedList.add(
        PaginatedList(list: [], pageSize: _pageSize, isLoading: true),
      );

      await tester.pumpWidget(_app(_builder(bloc: bloc)));
      await tester.pump();

      expect(find.text(_loadingInitial), findsOneWidget);
    });

    testWidgets('error when the list has an error', (tester) async {
      bloc.paginatedList.add(
        PaginatedList(
          list: [],
          pageSize: _pageSize,
          error: Exception('boom'),
        ),
      );

      await tester.pumpWidget(_app(_builder(bloc: bloc)));
      await tester.pump();

      expect(find.text('error: Exception: boom'), findsOneWidget);
    });

    testWidgets('success when the list has items', (tester) async {
      bloc.paginatedList.add(_page(3));

      await tester.pumpWidget(_app(_builder(bloc: bloc)));
      await tester.pump();

      expect(find.text('item 0'), findsOneWidget);
      expect(find.text('item 1'), findsOneWidget);
      expect(find.text('item 2'), findsOneWidget);
      expect(find.text(_nextPageLoading), findsNothing);
    });

    testWidgets('success with a loading row while the next page loads',
        (tester) async {
      bloc.paginatedList.add(_page(3, isLoading: true));

      await tester.pumpWidget(_app(_builder(bloc: bloc)));
      await tester.pump();

      expect(find.text('item 2'), findsOneWidget);
      expect(find.text(_nextPageLoading), findsOneWidget);
      expect(find.text(_loadingInitial), findsNothing);
    });

    testWidgets('again when the state stream emits', (tester) async {
      await tester.pumpWidget(_app(_builder(bloc: bloc)));

      bloc.paginatedList.add(
        PaginatedList(list: [], pageSize: _pageSize, isLoading: true),
      );
      await tester.pumpAndSettle();
      expect(find.text(_loadingInitial), findsOneWidget);

      bloc.paginatedList.add(_page(2));
      await tester.pumpAndSettle();
      expect(find.text('item 1'), findsOneWidget);

      bloc.paginatedList.add(
        PaginatedList(
          list: [],
          pageSize: _pageSize,
          error: Exception('boom'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('error: Exception: boom'), findsOneWidget);
    });

    testWidgets('using the bloc from RxBlocProvider when none is passed',
        (tester) async {
      bloc.paginatedList.add(_page(1));

      await tester.pumpWidget(
        _app(
          RxBlocProvider<_TestBloc>.value(
            value: bloc,
            child: _builder(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('item 0'), findsOneWidget);
    });

    testWidgets('the child inside wrapperBuilder', (tester) async {
      final wrappedBlocs = <_TestBloc>[];
      bloc.paginatedList.add(_page(1));

      await tester.pumpWidget(
        _app(
          _builder(
            bloc: bloc,
            wrapperBuilder: (context, bloc, child) {
              wrappedBlocs.add(bloc);
              return KeyedSubtree(key: const Key('wrapper'), child: child);
            },
          ),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byKey(const Key('wrapper')),
          matching: find.text('item 0'),
        ),
        findsOneWidget,
      );
      expect(wrappedBlocs, isNotEmpty);
      expect(wrappedBlocs, everyElement(same(bloc)));
    });
  });

  group('RxPaginatedBuilder onBottomScrolled', () {
    Future<List<_TestBloc>> scroll(
      WidgetTester tester, {
      required PaginatedList<int> list,
      required double by,
      bool enableOnBottomScrolledCallback = true,
    }) async {
      final calls = <_TestBloc>[];
      bloc.paginatedList.add(list);

      await tester.pumpWidget(
        _app(
          _builder(
            bloc: bloc,
            onBottomScrolled: calls.add,
            enableOnBottomScrolledCallback: enableOnBottomScrolledCallback,
          ),
        ),
      );
      await tester.pump();

      await tester.drag(find.byType(ListView), Offset(0, -by));
      await tester.pump();

      return calls;
    }

    testWidgets('is called when scrolled to the bottom', (tester) async {
      final calls = await scroll(
        tester,
        list: _page(30, totalCount: 100),
        by: 3000,
      );

      expect(calls, isNotEmpty);
      expect(calls, everyElement(same(bloc)));
    });

    testWidgets('is not called before reaching the scroll threshold',
        (tester) async {
      final calls = await scroll(
        tester,
        list: _page(30, totalCount: 100),
        by: 500,
      );

      expect(calls, isEmpty);
    });

    testWidgets('is not called when there is no next page', (tester) async {
      final calls = await scroll(
        tester,
        list: _page(30, totalCount: 30),
        by: 3000,
      );

      expect(calls, isEmpty);
    });

    testWidgets('is not called while a page is loading', (tester) async {
      final calls = await scroll(
        tester,
        list: _page(30, totalCount: 100, isLoading: true),
        by: 3000,
      );

      expect(calls, isEmpty);
    });

    testWidgets('is not called when the callback is disabled', (tester) async {
      final calls = await scroll(
        tester,
        list: _page(30, totalCount: 100),
        by: 3000,
        enableOnBottomScrolledCallback: false,
      );

      expect(calls, isEmpty);
    });
  });

  testWidgets('RxPaginatedBuilder onScrolled reports scrolled and top',
      (tester) async {
    final values = <bool>[];
    bloc.paginatedList.add(_page(30, totalCount: 100));

    await tester.pumpWidget(
      _app(_builder(bloc: bloc, onScrolled: values.add)),
    );
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();
    expect(values, [true]);

    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pump();
    expect(values, [true, false]);
  });

  group('RxPaginatedBuilder.withRefreshIndicator', () {
    Widget refreshBuilder({
      Future<void> Function(_TestBloc)? onRefresh,
      void Function(_TestBloc)? onBottomScrolled,
    }) =>
        RxPaginatedBuilder<_TestBloc, int>.withRefreshIndicator(
          bloc: bloc,
          state: (bloc) => bloc.paginatedList,
          buildSuccess: _buildSuccess,
          buildError: _buildError,
          buildLoading: _buildLoading,
          onRefresh: onRefresh ?? (_) async {},
          onBottomScrolled: onBottomScrolled ?? (_) {},
        );

    testWidgets('wraps the list in a RefreshIndicator', (tester) async {
      bloc.paginatedList.add(_page(3));

      await tester.pumpWidget(_app(refreshBuilder()));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.text('item 0'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('calls onRefresh with the bloc on pull-to-refresh',
        (tester) async {
      final refreshed = <_TestBloc>[];
      bloc.paginatedList.add(_page(30, totalCount: 100));

      await tester.pumpWidget(
        _app(refreshBuilder(onRefresh: (bloc) async => refreshed.add(bloc))),
      );
      await tester.pump();

      await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      expect(refreshed, [bloc]);
    });

    testWidgets('still calls onBottomScrolled', (tester) async {
      final calls = <_TestBloc>[];
      bloc.paginatedList.add(_page(30, totalCount: 100));

      await tester.pumpWidget(
        _app(refreshBuilder(onBottomScrolled: calls.add)),
      );
      await tester.pump();

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pump();

      expect(calls, isNotEmpty);
      expect(calls, everyElement(same(bloc)));
    });
  });
}

const _pageSize = 10;
const _loadingNoData = 'loading: no data';
const _loadingInitial = 'loading: initial';
const _nextPageLoading = 'loading: next page';

class _TestBloc implements RxBlocTypeBase {
  final paginatedList = BehaviorSubject<PaginatedList<int>>();

  @override
  void dispose() => paginatedList.close();
}

PaginatedList<int> _page(
  int count, {
  int? totalCount,
  bool isLoading = false,
}) =>
    PaginatedList(
      list: List.generate(count, (index) => index),
      pageSize: _pageSize,
      totalCount: totalCount,
      isLoading: isLoading,
      isInitialized: true,
    );

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

RxPaginatedBuilder<_TestBloc, int> _builder({
  _TestBloc? bloc,
  void Function(_TestBloc)? onBottomScrolled,
  void Function(bool)? onScrolled,
  bool enableOnBottomScrolledCallback = true,
  Widget Function(BuildContext, _TestBloc, Widget)? wrapperBuilder,
}) =>
    RxPaginatedBuilder<_TestBloc, int>(
      bloc: bloc,
      state: (bloc) => bloc.paginatedList,
      buildSuccess: _buildSuccess,
      buildError: _buildError,
      buildLoading: _buildLoading,
      onBottomScrolled: onBottomScrolled ?? (_) {},
      onScrolled: onScrolled,
      enableOnBottomScrolledCallback: enableOnBottomScrolledCallback,
      wrapperBuilder: wrapperBuilder,
    );

Widget _buildSuccess(
  BuildContext context,
  PaginatedList<int> list,
  _TestBloc bloc,
) =>
    ListView.builder(
      itemCount: list.itemCount,
      itemExtent: 100,
      itemBuilder: (context, index) {
        final item = list.getItem(index);
        return Text(item == null ? _nextPageLoading : 'item $item');
      },
    );

Widget _buildError(
  BuildContext context,
  PaginatedList<int> list,
  _TestBloc bloc,
) =>
    Text('error: ${list.error}');

Widget _buildLoading(
  BuildContext context,
  PaginatedList<int>? list,
  _TestBloc bloc,
) =>
    Text(list == null ? _loadingNoData : _loadingInitial);
