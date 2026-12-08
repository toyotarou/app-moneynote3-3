import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../../collections/bank_name.dart';
import '../../collections/emoney_name.dart';
import '../../collections/money.dart';
import '../../controllers/controllers_mixin.dart';
import '../../extensions/extensions.dart';

import '../../utilities/utilities.dart';
import 'parts/money_list_display_cell.dart';

class MoneyListAlert extends ConsumerStatefulWidget {
  const MoneyListAlert({
    super.key,
    required this.date,
    required this.isar,
    this.moneyList,
    this.bankNameList,
    this.emoneyNameList,
    required this.bankPricePadMap,
  });

  final DateTime date;
  final Isar isar;

  final List<Money>? moneyList;

  final List<BankName>? bankNameList;
  final List<EmoneyName>? emoneyNameList;

  final Map<String, Map<String, int>> bankPricePadMap;

  @override
  ConsumerState<MoneyListAlert> createState() => _MoneyListAlertState();
}

class _MoneyListAlertState extends ConsumerState<MoneyListAlert> with ControllersMixin<MoneyListAlert> {
  final Utility _utility = Utility();

  final Map<String, Money> _dateMoneyMap = <String, Money>{};

  Map<String, String> _holidayMap = <String, String>{};

  /// テーブルの横スクロール（下のスクラッチパッドからも動かす）
  final ScrollController _horizontalScrollController = ScrollController();

  /// テーブル本体とスクラッチパッドの位置を測るためのキー
  final GlobalKey _tableKey = GlobalKey();
  final GlobalKey _scratchPadKey = GlobalKey();

  /// テーブルの下端がスクラッチパッドに迫ったら、スクラッチパッドを隠す
  bool _hideScratchPad = false;

  ///
  @override
  void initState() {
    super.initState();

    _makeDateMoneyMap();
  }

  ///
  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  ///
  void _checkScratchPadOverlap() {
    final RenderBox? tableBox = _tableKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? padBox = _scratchPadKey.currentContext?.findRenderObject() as RenderBox?;

    if (tableBox == null || padBox == null || !tableBox.hasSize || !padBox.hasSize) {
      return;
    }

    final double tableBottom = tableBox.localToGlobal(Offset(0, tableBox.size.height)).dy;
    final double padTop = padBox.localToGlobal(Offset.zero).dy;

    // テーブルの下端が、スクラッチパッドの上端から 10 の位置を越えたら隠す
    final bool hide = tableBottom > padTop - 10;

    if (mounted && hide != _hideScratchPad) {
      setState(() => _hideScratchPad = hide);
    }
  }

  ///
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkScratchPadOverlap());

    return AlertDialog(
      titlePadding: EdgeInsets.zero,
      contentPadding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        width: double.infinity,
        height: double.infinity,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: 'KiwiMaru', fontSize: 12),
          child: Stack(
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 20),
                  Container(width: context.screenSize.width),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[const Text('月間金額推移'), Text(widget.date.yyyymm)],
                  ),
                  Divider(color: Colors.white.withOpacity(0.4), thickness: 5),
                  if (widget.moneyList!.isNotEmpty) ...<Widget>[
                    SizedBox(height: context.screenSize.height * 0.7, child: _dispDateMoneyList())
                  ],
                  if (widget.moneyList!.isEmpty) ...<Widget>[
                    const Text('no data', style: TextStyle(color: Colors.yellowAccent, fontSize: 12)),
                  ],
                ],
              ),

              /// テーブルを左右に動かすスクラッチパッド（ダイアログの下）
              if (widget.moneyList!.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 20,
                  child: IgnorePointer(
                    ignoring: _hideScratchPad,
                    child: AnimatedOpacity(
                      opacity: _hideScratchPad ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: GestureDetector(
                        key: _scratchPadKey,
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragUpdate: (DragUpdateDetails details) {
                          if (!_horizontalScrollController.hasClients) {
                            return;
                          }

                          // テーブルを直接こするのと同じ向き（指を左に動かすと、右側の列が出てくる）
                          final ScrollPosition position = _horizontalScrollController.position;
                          final double newOffset = (position.pixels - details.delta.dx)
                              .clamp(position.minScrollExtent, position.maxScrollExtent);

                          _horizontalScrollController.jumpTo(newOffset);
                        },
                        // 指を離したときの勢いで、テーブルを少し流す（テーブルを直接こすったときと同じ動き）
                        onHorizontalDragEnd: (DragEndDetails details) {
                          if (!_horizontalScrollController.hasClients) {
                            return;
                          }

                          final ScrollPosition position = _horizontalScrollController.position;

                          if (position is ScrollPositionWithSingleContext) {
                            // 指の速さは「右向きがプラス」、スクロールは「右側の列が出る向きがプラス」なので、向きを反転する
                            position.goBallistic(-(details.primaryVelocity ?? 0));
                          }
                        },
                        child: Container(
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.swap_horiz, color: Colors.white.withOpacity(0.4), size: 32),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  ///
  void _makeDateMoneyMap() {
    if (widget.moneyList!.isNotEmpty) {
      for (final Money element in widget.moneyList!) {
        _dateMoneyMap[element.date] = element;
      }
    }
  }

  ///
  Widget _dispDateMoneyList() {
    if (_dateMoneyMap.isEmpty) {
      return const SizedBox.shrink();
    }

    if (holidayState.holidayMap.value != null) {
      _holidayMap = holidayState.holidayMap.value!;
    }

    //---------------------// 見出し行
    final List<Widget> list = <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          _displayBlank(),
          const SizedBox(width: 10),
          _displayCurrencyMidashi(),
          const SizedBox(width: 10),
          _displayBankMidashi(),
          const SizedBox(width: 10),
          _displayEmoneyMidashi(),
        ],
      )
    ];
    //---------------------// 見出し行

    final List<Widget> list2 = <Widget>[];

    _dateMoneyMap
      ..forEach((String key, Money value) {
        final DateTime genDate = DateTime.parse('$key 00:00:00');

        if (widget.date.yyyymm == genDate.yyyymm) {
          list.add(DecoratedBox(
            decoration: BoxDecoration(
              color:
                  _utility.getYoubiColor(date: genDate.yyyymmdd, youbiStr: genDate.youbiStr, holidayMap: _holidayMap),
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(height: 20, width: 100),
                const SizedBox(width: 10),
                _displayCurrencyList(value: value),
                const SizedBox(width: 10),
                _displayBankList(date: genDate),
                const SizedBox(width: 10),
                _displayEmoneyList(date: genDate),
              ],
            ),
          ));
        }
      })
      ..forEach((String key, Money value) {
        final DateTime genDate = DateTime.parse('$key 00:00:00');

        if (widget.date.yyyymm == genDate.yyyymm) {
          list2.add(DecoratedBox(
            decoration: BoxDecoration(
              color:
                  _utility.getYoubiColor(date: genDate.yyyymmdd, youbiStr: genDate.youbiStr, holidayMap: _holidayMap),
            ),
            child: Row(
              children: <Widget>[
                _displayDate(date: genDate),
              ],
            ),
          ));
        }
      });

    return SingleChildScrollView(
      child: Stack(
        key: _tableKey,
        children: <Widget>[
          DefaultTextStyle(
            style: const TextStyle(fontSize: 10),
            child: Column(children: <Widget>[const SizedBox(height: 36), Column(children: list2)]),
          ),
          SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: DefaultTextStyle(
              style: const TextStyle(fontSize: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: list),
            ),
          ),
        ],
      ),
    );
  }

  ///
  Widget _displayBlank() {
    return const MoneyListDisplayCell(
      widget: Text(''),
      width: 100,
      color: Colors.transparent,
      borderColor: Colors.transparent,
      alignment: Alignment.topLeft,
    );
  }

  ///
  Widget _displayCurrencyMidashi() {
    const int width = 70;
    final Color color = Colors.yellowAccent.withOpacity(0.1);
    const double minHeight = 30.0;

    return Row(
      children: <Widget>[
        MoneyListDisplayCell(
          widget: const Text('10000'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('5000'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('2000'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('1000'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('500'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('100'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('50'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('10'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('5'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
        MoneyListDisplayCell(
          widget: const Text('1'),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        ),
      ],
    );
  }

  ///
  Widget _displayDate({required DateTime date}) {
    return MoneyListDisplayCell(
      widget: Text('${date.yyyymmdd}（${date.youbiStr.substring(0, 3)}）'),
      width: 100,
      minHeight: 15,
      color: Colors.transparent,
      borderColor: Colors.white.withOpacity(0.2),
      alignment: Alignment.topLeft,
    );
  }

  ///
  Widget _displayCurrencyList({required Money value}) {
    const int width = 70;
    const Color color = Colors.transparent;

    const double minHeight = 15.0;

    return Row(
      children: <Widget>[
        MoneyListDisplayCell(
          widget: Text(value.yen_10000.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_5000.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_2000.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_1000.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_500.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_100.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_50.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_10.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_5.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
        MoneyListDisplayCell(
          widget: Text(value.yen_1.toString().toCurrency()),
          width: width.toDouble(),
          minHeight: minHeight,
          color: color,
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.topRight,
        ),
      ],
    );
  }

  ///
  Widget _displayBankMidashi() {
    return Row(
      children: widget.bankNameList!.map((BankName e) {
        return MoneyListDisplayCell(
          widget: Column(children: <Widget>[Text(e.bankName), Text(e.branchName)]),
          width: 100,
          minHeight: 30,
          color: Colors.yellowAccent.withOpacity(0.1),
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        );
      }).toList(),
    );
  }

  ///
  Widget _displayBankList({required DateTime date}) {
    const double minHeight = 15.0;

    return (widget.bankNameList!.isNotEmpty)
        ? Row(
            children: widget.bankNameList!.map((BankName e) {
              final Map<String, int>? bankPricePadData = widget.bankPricePadMap['${e.depositType}-${e.id}'];

              if (bankPricePadData == null) {
                return MoneyListDisplayCell(
                  widget: const Text('0'),
                  width: 100,
                  minHeight: minHeight,
                  color: Colors.transparent,
                  borderColor: Colors.white.withOpacity(0.2),
                  alignment: Alignment.topRight,
                );
              }

              return MoneyListDisplayCell(
                widget: Text((bankPricePadData[date.yyyymmdd] != null)
                    ? bankPricePadData[date.yyyymmdd].toString().toCurrency()
                    : 0.toString()),
                width: 100,
                minHeight: minHeight,
                color: Colors.transparent,
                borderColor: Colors.white.withOpacity(0.2),
                alignment: Alignment.topRight,
              );
            }).toList(),
          )
        : const SizedBox.shrink();
  }

  ///
  Widget _displayEmoneyMidashi() {
    return Row(
      children: widget.emoneyNameList!.map((EmoneyName e) {
        return MoneyListDisplayCell(
          widget: Text(e.emoneyName),
          width: 100,
          minHeight: 30,
          color: Colors.yellowAccent.withOpacity(0.1),
          borderColor: Colors.white.withOpacity(0.2),
          alignment: Alignment.center,
        );
      }).toList(),
    );
  }

  ///
  Widget _displayEmoneyList({required DateTime date}) {
    const double minHeight = 15.0;

    return (widget.emoneyNameList!.isNotEmpty)
        ? Row(
            children: widget.emoneyNameList!.map((EmoneyName e) {
              final Map<String, int>? bankPricePadData = widget.bankPricePadMap['${e.depositType}-${e.id}'];

              if (bankPricePadData == null) {
                return MoneyListDisplayCell(
                  widget: const Text('0'),
                  width: 100,
                  minHeight: minHeight,
                  color: Colors.transparent,
                  borderColor: Colors.white.withOpacity(0.2),
                  alignment: Alignment.topRight,
                );
              }

              return MoneyListDisplayCell(
                widget: Text((bankPricePadData[date.yyyymmdd] != null)
                    ? bankPricePadData[date.yyyymmdd].toString().toCurrency()
                    : 0.toString()),
                width: 100,
                minHeight: minHeight,
                color: Colors.transparent,
                borderColor: Colors.white.withOpacity(0.2),
                alignment: Alignment.topRight,
              );
            }).toList(),
          )
        : const SizedBox.shrink();
  }
}
