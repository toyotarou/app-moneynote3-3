// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:isar/isar.dart';
import '../../collections/spend_time_place.dart';
import '../../extensions/extensions.dart';
import 'page/all_total_money_graph_page.dart';

class TabInfo {
  TabInfo(this.label, this.widget, {this.highlight = false});

  String label;
  Widget widget;
  bool highlight;
}

class AllTotalMoneyGraphAlert extends StatefulWidget {
  const AllTotalMoneyGraphAlert(
      {super.key,
      required this.allTotalMoneyMap,
      required this.years,
      required this.isar,
      required this.monthlyDateSumMap,
      required this.bankPriceTotalPadMap,
      required this.monthlySpendMap,
      required this.thisMonthSpendTimePlaceList,
      required this.allSpendTimePlaceList});

  final Map<String, int> allTotalMoneyMap;
  final List<int> years;
  final Isar isar;
  final Map<String, int> monthlyDateSumMap;
  final Map<String, int> bankPriceTotalPadMap;
  final Map<String, int> monthlySpendMap;
  final List<SpendTimePlace> thisMonthSpendTimePlaceList;
  final List<SpendTimePlace> allSpendTimePlaceList;

  ///
  @override
  State<AllTotalMoneyGraphAlert> createState() => _AllTotalMoneyGraphAlertState();
}

class _AllTotalMoneyGraphAlertState extends State<AllTotalMoneyGraphAlert> {
  List<TabInfo> _tabs = <TabInfo>[];

  GlobalKey globalKey = GlobalKey();

  double alertWidth = 0;

  /// 拡大モード中はタブの横スワイプを止める（ピンチ・ドラッグがタブ切り替えに取られるため）
  bool _zoomMode = false;

  ///
  void _onZoomModeChanged(bool zoomMode) {
    if (mounted && zoomMode != _zoomMode) {
      setState(() => _zoomMode = zoomMode);
    }
  }

  ///
  @override
  Widget build(BuildContext context) {
    _makeTab();

    WidgetsBinding.instance.addPostFrameCallback(
      (Duration timeStamp) {
        final double? width = globalKey.currentContext?.size?.width;

        // 幅が変わったときだけ setState する
        // （以前は毎回 setState → build → また setState … と毎フレーム再ビルドし続けていた）
        if (mounted && width != null && width != alertWidth) {
          setState(() => alertWidth = width);
        }
      },
    );

    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: AppBar(
            backgroundColor: Colors.transparent,
            //-------------------------//これを消すと「←」が出てくる（消さない）
            leading: const Icon(
              Icons.check_box_outline_blank,
              color: Colors.transparent,
            ),
            //-------------------------//これを消すと「←」が出てくる（消さない）

            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.blueAccent,
              // タブを押して切り替えたら、拡大モードの横スワイプ停止を解除する（切り替え先のグラフは拡大していないため）
              onTap: (int index) => _onZoomModeChanged(false),
              tabs: _tabs.map((TabInfo tab) {
                return Tab(
                  child: Text(
                    tab.label,
                    style: TextStyle(
                      fontSize: 14,
                      color: tab.highlight ? Colors.greenAccent : Colors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        body: Container(
          key: globalKey,
          child: Column(
            children: <Widget>[
              Container(width: context.screenSize.width),
              Expanded(
                child: TabBarView(
                  physics: _zoomMode ? const NeverScrollableScrollPhysics() : null,
                  children: _tabs.map((TabInfo tab) => tab.widget).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ///
  void _makeTab() {
    _tabs = <TabInfo>[];

    final Map<int, List<Map<String, int>>> map = <int, List<Map<String, int>>>{};

    final Map<int, List<int>> map2 = <int, List<int>>{};

    widget.allTotalMoneyMap
      ..forEach((String key, int value) {
        final List<String> exKey = key.split('-');
        map[exKey[0].toInt()] = <Map<String, int>>[];

        map2[exKey[0].toInt()] = <int>[];
      })
      ..forEach((String key, int value) {
        final List<String> exKey = key.split('-');
        map[exKey[0].toInt()]?.add(<String, int>{key: value});

        map2[exKey[0].toInt()]?.add(exKey[1].toInt());
      });

    final Map<int, List<int>> map3 = <int, List<int>>{};

    map2.forEach((int key, List<int> value) {
      final List<int> monthList = <int>[];

      for (final int element in value) {
        if (!monthList.contains(element)) {
          monthList.add(element);
        }
      }

      map3[key] = monthList;
    });

    _tabs.add(TabInfo(
        '[ALL]',
        AllTotalMoneyGraphPage(
          dataMap: map,
          alertWidth: alertWidth,
          monthList: const <int>[],
          isar: widget.isar,
          monthlyDateSumMap: widget.monthlyDateSumMap,
          bankPriceTotalPadMap: widget.bankPriceTotalPadMap,
          monthlySpendMap: widget.monthlySpendMap,
          thisMonthSpendTimePlaceList: widget.thisMonthSpendTimePlaceList,
          allSpendTimePlaceList: widget.allSpendTimePlaceList,
          onZoomModeChanged: _onZoomModeChanged,
        ),
        highlight: true));

    widget.years
      ..sort((int a, int b) => a.compareTo(b))
      ..forEach((int element) {
        if (map[element]!.length > 1) {
          _tabs.add(TabInfo(
            element.toString(),
            AllTotalMoneyGraphPage(
              year: element,
//              data: map[element],
              dataMap: map,
              alertWidth: alertWidth,
              monthList: map3[element] ?? <int>[],
              isar: widget.isar,
              monthlyDateSumMap: widget.monthlyDateSumMap,
              bankPriceTotalPadMap: widget.bankPriceTotalPadMap,
              monthlySpendMap: widget.monthlySpendMap,
              thisMonthSpendTimePlaceList: widget.thisMonthSpendTimePlaceList,
              allSpendTimePlaceList: widget.allSpendTimePlaceList,
              onZoomModeChanged: _onZoomModeChanged,
            ),
          ));
        }
      });
  }
}
