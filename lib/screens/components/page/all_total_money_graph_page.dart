// ignore_for_file: depend_on_referenced_packages

import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../../../collections/spend_time_place.dart';
import '../../../controllers/controllers_mixin.dart';
import '../../../extensions/extensions.dart';

import '../money_graph_alert.dart';
import '../parts/money_dialog.dart';

class AllTotalMoneyGraphPage extends ConsumerStatefulWidget {
  const AllTotalMoneyGraphPage({
    super.key,
//    this.data,
    this.year,
    required this.alertWidth,
    required this.monthList,
    required this.isar,
    required this.monthlyDateSumMap,
    required this.bankPriceTotalPadMap,
    required this.monthlySpendMap,
    required this.thisMonthSpendTimePlaceList,
    required this.allSpendTimePlaceList,
    required this.dataMap,
    this.onZoomModeChanged,
  });

//  final List<Map<String, int>>? data;
  final int? year;
  final double alertWidth;
  final List<int> monthList;
  final Isar isar;
  final Map<String, int> monthlyDateSumMap;
  final Map<String, int> bankPriceTotalPadMap;
  final Map<String, int> monthlySpendMap;
  final List<SpendTimePlace> thisMonthSpendTimePlaceList;
  final List<SpendTimePlace> allSpendTimePlaceList;
  final Map<int, List<Map<String, int>>> dataMap;

  /// 拡大モードの切り替えを親（タブの横スワイプを止めるため）に知らせる
  final ValueChanged<bool>? onZoomModeChanged;

  @override
  ConsumerState<AllTotalMoneyGraphPage> createState() => _AllTotalMoneyGraphPageState();
}

class _AllTotalMoneyGraphPageState extends ConsumerState<AllTotalMoneyGraphPage>
    with ControllersMixin<AllTotalMoneyGraphPage> {
  LineChartData graphData = LineChartData();
  LineChartData graphData2 = LineChartData();
  LineChartData graphData3 = LineChartData();

  List<FlSpot> _flspots = <FlSpot>[];
  Map<String, int> _dateToX = <String, int>{};

  /// [ALL] のときに月の区切り線を引く x（各月1日の位置）
  Set<int> _monthStartX = <int>{};

  int graphMin = 0;
  int graphMax = 0;

  double? _startY;
  double? _endY;
  String _startDate = '';
  String _endDate = '';

  final TransformationController _transformationController = TransformationController();
  bool _zoomMode = false;
  double _currentScale = 1.0;

  ///
  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformChanged);
  }

  ///
  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  ///
  void _onTransformChanged() {
    if (!_zoomMode) {
      return;
    }
    final double scale = _transformationController.value.getMaxScaleOnAxis();
    if (scale != _currentScale) {
      setState(() {
        _currentScale = scale;
      });
    }
  }

  ///
  Widget _zoomableChart(Widget chart) {
    if (!_zoomMode) {
      return chart;
    }

    /// 3枚重ねのグラフ（目盛り・月の勢い線・本体）が同じコントローラを使うので、拡大・移動が揃う
    return InteractiveViewer(
      transformationController: _transformationController,
      minScale: 1.0,
      maxScale: 10.0,
      child: AbsorbPointer(child: chart),
    );
  }

  ///
  @override
  Widget build(BuildContext context) {
    _setChartData();

    double circleAvatarWidth = (widget.alertWidth / widget.monthList.length) * 0.3;

    if (circleAvatarWidth > 15) {
      circleAvatarWidth = 15;
    }

    return AlertDialog(
      backgroundColor: Colors.transparent,
      contentPadding: EdgeInsets.zero,
      content: Stack(
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(width: context.screenSize.width),
              const SizedBox(height: 30),
              Divider(color: Colors.white.withOpacity(0.4), thickness: 5),
              Expanded(child: _zoomableChart(LineChart(graphData2))),
              SizedBox(
                height: 60,
                child: Column(
                  children: <Widget>[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: widget.monthList.map((int e) {
                        return GestureDetector(
                          onTap: () {
                            appParamNotifier.setSelectedGraphMonth(month: e);

                            if (widget.year != null) {
                              MoneyDialog(
                                context: context,
                                widget: MoneyGraphAlert(
                                  date: DateTime(widget.year!, e),
                                  isar: widget.isar,
                                  monthlyDateSumMap: widget.monthlyDateSumMap,
                                  bankPriceTotalPadMap: widget.bankPriceTotalPadMap,
                                  monthlySpendMap: widget.monthlySpendMap,
                                  graphMin: graphMin,
                                  graphMax: graphMax,
                                  thisMonthSpendTimePlaceList: widget.thisMonthSpendTimePlaceList,
                                  monthSTPList: widget.allSpendTimePlaceList
                                      .where((SpendTimePlace element) =>
                                          element.date.split('-')[1] == e.toString().padLeft(2, '0'))
                                      .toList(),
                                ),
                                executeFunctionWhenDialogClose: true,
                                ref: ref,
                                from: 'AllTotalMoneyGraphPage',
                              );
                            }
                          },
                          child: CircleAvatar(
                            radius: circleAvatarWidth,
                            backgroundColor: (appParamState.selectedGraphMonth == e)
                                ? Colors.yellowAccent.withOpacity(0.2)
                                : Colors.white.withOpacity(0.2),
                            child: Text(
                              e.toString(),
                              style: TextStyle(
                                fontSize: circleAvatarWidth * 0.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(width: context.screenSize.width),
              const SizedBox(height: 30),
              Divider(color: Colors.white.withOpacity(0.4), thickness: 5),
              Expanded(child: _zoomableChart(LineChart(graphData3))),
              const SizedBox(height: 60),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(width: context.screenSize.width),
              const SizedBox(height: 30),
              Divider(color: Colors.white.withOpacity(0.4), thickness: 5),
              Expanded(child: _zoomableChart(LineChart(graphData))),
              const SizedBox(height: 60),
            ],
          ),

          ///
          if (_startY != null && _endY != null && graphMax > graphMin)
            IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(width: context.screenSize.width),
                  const SizedBox(height: 30),
                  const Divider(color: Colors.transparent, thickness: 5),
                  Expanded(
                    child: Align(
                      alignment: Alignment(
                        0.92,
                        ((((graphMax - ((_startY! + _endY!) / 2.0)) / (graphMax - graphMin)) * 2) - 1).clamp(-1.0, 1.0),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const <BoxShadow>[BoxShadow(blurRadius: 4, spreadRadius: 1)],
                        ),
                        child: Text(
                          _formatDelta(_endY! - _startY!),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 60),
                ],
              ),
            ),

          /// 拡大ボタン（[ALL] などのタブの下の空きスペース）
          Positioned(
            top: 0,
            left: 0,
            child: SizedBox(
              height: 30,
              child: Row(
                children: <Widget>[
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                    iconSize: 20,
                    onPressed: () {
                      setState(() {
                        _zoomMode = !_zoomMode;
                        if (!_zoomMode) {
                          _transformationController.value = Matrix4.identity();
                          _currentScale = 1.0;
                        }
                      });

                      widget.onZoomModeChanged?.call(_zoomMode);
                    },
                    icon: Icon(Icons.expand, color: _zoomMode ? Colors.yellowAccent : Colors.white),
                  ),
                  // エキスパンドアイコンで非拡大に戻せるので、リセットボタンは不要（コメントアウト）
                  // if (_zoomMode) ...<Widget>[
                  //   IconButton(
                  //     padding: EdgeInsets.zero,
                  //     constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  //     iconSize: 20,
                  //     onPressed: () => setState(() {
                  //       _transformationController.value = Matrix4.identity();
                  //       _currentScale = 1.0;
                  //     }),
                  //     icon: const Icon(Icons.lock_reset),
                  //   ),
                  // ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  ///
  void _setChartData() {
    _flspots = <FlSpot>[];
    _dateToX = <String, int>{};

    _startY = null;
    _endY = null;
    _startDate = '';
    _endDate = '';

    String lastDate = '';
    int lastTotal = 0;

    int i = 0;
    final List<int> list = <int>[];

    widget.dataMap.forEach((int key, List<Map<String, int>> value) {
      bool flag = false;

      if (widget.year != null) {
        if (key == widget.year) {
          flag = true;
        }
      } else {
        flag = true;
      }

      if (flag) {
        for (final Map<String, int> element in value) {
          for (final MapEntry<String, int> element2 in element.entries) {
            _flspots.add(FlSpot((i + 1).toDouble(), element2.value.toDouble()));
            _dateToX[element2.key] = i + 1;

            list.add(element2.value);

            lastDate = element2.key;

            if (element2.value > 0) {
              lastTotal = element2.value;

              if (_startY == null) {
                _startY = element2.value.toDouble();
                _startDate = element2.key;
              }

              _endY = element2.value.toDouble();
              _endDate = element2.key;
            }

            i++;
          }
        }
      }
    });

    _monthStartX = _dateToX.entries
        .where((MapEntry<String, int> e) => e.key.split('-').length == 3 && e.key.split('-')[2] == '01')
        .map((MapEntry<String, int> e) => e.value)
        .toSet();

    final List<String> exLastDate = lastDate.split('-');

    if (exLastDate[0] != '') {
      final int lastDateMonthLastDay = DateTime(exLastDate[0].toInt(), exLastDate[1].toInt() + 1, 0).day;

      for (int i = list.length; i <= (list.length + (lastDateMonthLastDay - exLastDate[2].toInt())); i++) {
        _flspots.add(FlSpot(i.toDouble(), lastTotal.toDouble()));
      }
    }

    if (list.isNotEmpty) {
      const int warisuu = 500000;
      final int minValue = list.reduce(min);
      final int maxValue = list.reduce(max);

      graphMin = ((minValue / warisuu).floor()) * warisuu;
      graphMax = ((maxValue / warisuu).ceil()) * warisuu;

      graphData = LineChartData(
        ///
        minX: 1,
        maxX: _flspots.length.toDouble(),
        //
        minY: graphMin.toDouble(),
        maxY: graphMax.toDouble(),

        ///
        lineTouchData: (widget.year == null)
            ? const LineTouchData(enabled: false)
            : LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                    tooltipRoundedRadius: 2,
                    getTooltipItems: (List<LineBarSpot> touchedSpots) {
                      final List<LineTooltipItem> list = <LineTooltipItem>[];

                      for (final LineBarSpot element in touchedSpots) {
                        if (widget.year != null) {
                          final TextStyle textStyle = TextStyle(
                            color: element.bar.gradient?.colors.first ?? element.bar.color ?? Colors.blueGrey,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          );

                          final String price = element.y.round().toString().split('.')[0].toCurrency();

                          final String day = DateTime(widget.year!).add(Duration(days: element.x.toInt() - 1)).yyyymmdd;

                          list.add(
                            LineTooltipItem(
                              '$day\n$price',
                              textStyle,
                              textAlign: TextAlign.end,
                            ),
                          );
                        }
                      }

                      return list;
                    }),
              ),

        ///
        gridData: FlGridData(
          verticalInterval: 1,
          getDrawingVerticalLine: (double value) {
            // final int day =
            //     (widget.year != null) ? DateTime(widget.year!).add(Duration(days: value.toInt() - 1)).day : 0;
            // [ALL] のときも、各月1日の位置を day == 1 として月の区切り線を引く
            final int day = (widget.year != null)
                ? DateTime(widget.year!).add(Duration(days: value.toInt() - 1)).day
                : (_monthStartX.contains(value.toInt()) ? 1 : 0);

            final DateTime today = DateTime.now();
            final DateTime newYear = DateTime(today.year);
            int dayOfYear = today.difference(newYear).inDays + 1;

            if (widget.year != DateTime.now().year) {
              dayOfYear = -1;
            }

            return FlLine(
              color: (value.toInt() == dayOfYear)
                  ? const Color(0xFFFBB6CE).withOpacity(0.3)
                  : (day == 1)
                      ? Colors.yellowAccent.withOpacity(0.3)
                      : Colors.transparent,
              strokeWidth: (value.toInt() == dayOfYear) ? 3 : 1,
            );
          },
        ),

        ///
        titlesData: const FlTitlesData(show: false),

        ///
        borderData: FlBorderData(show: false),

        ///
        lineBarsData: <LineChartBarData>[
          LineChartBarData(
            spots: _flspots,
            color: (widget.year == null) ? Colors.greenAccent : Colors.yellowAccent,
            dotData: const FlDotData(show: false),
            // barWidth: 1,
            barWidth: 1.0 / _currentScale,
          ),
        ],

        ///
        extraLinesData: ExtraLinesData(
          horizontalLines: <HorizontalLine>[
            if (_startY != null)
              HorizontalLine(
                y: _startY!,
                color: Colors.redAccent,
                dashArray: const <int>[6, 6],
                label: HorizontalLineLabel(
                  show: true,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  labelResolver: (_) => ' $_startDate ',
                  padding: const EdgeInsets.only(left: 6, bottom: 2),
                ),
              ),
            if (_endY != null)
              HorizontalLine(
                y: _endY!,
                color: Colors.redAccent,
                dashArray: const <int>[6, 6],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.bottomLeft,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  labelResolver: (_) => ' $_endDate  ${_formatDelta(_endY! - _startY!)} ',
                  padding: const EdgeInsets.only(left: 6, top: 2),
                ),
              ),
          ],
        ),
      );

      graphData3 = LineChartData(
        minX: 1,
        maxX: _flspots.length.toDouble(),
        minY: graphMin.toDouble(),
        maxY: graphMax.toDouble(),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: _buildMonthlyMomentumLines(),
      );

      graphData2 = LineChartData(
        ///
        minX: 1,
        maxX: _flspots.length.toDouble(),
        //
        minY: graphMin.toDouble(),
        maxY: graphMax.toDouble(),

        borderData: FlBorderData(show: false),

        ///
        lineTouchData: const LineTouchData(enabled: false),

        ///
        gridData: const FlGridData(show: false),

        ///
        titlesData: FlTitlesData(
          //-------------------------// 上部の目盛り
          topTitles: const AxisTitles(),
          //-------------------------// 上部の目盛り

          //-------------------------// 下部の目盛り
          bottomTitles: const AxisTitles(),
          //-------------------------// 下部の目盛り

          //-------------------------// 左側の目盛り
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 70,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value == graphMin || value == graphMax) {
                  return const SizedBox();
                }

                return SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      value.toInt().toString().toCurrency(),
                      style: const TextStyle(fontSize: 10),
                    ));
              },
            ),
          ),
          //-------------------------// 左側の目盛り

          //-------------------------// 右側の目盛り
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 70,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value == graphMin || value == graphMax) {
                  return const SizedBox();
                }

                return SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      value.toInt().toString().toCurrency(),
                      style: const TextStyle(fontSize: 10),
                    ));
              },
            ),
          ),
          //-------------------------// 右側の目盛り
        ),

        ///
        lineBarsData: <LineChartBarData>[],
      );
    }
  }

  ///
  String _formatDelta(double d) {
    final String s = d.round().toString().toCurrency();
    return d >= 0 ? '+$s' : s;
  }

  ///
  List<LineChartBarData> _buildMonthlyMomentumLines() {
    final List<LineChartBarData> result = <LineChartBarData>[];

    if (_flspots.length < 2) {
      return result;
    }

    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final List<int> years = widget.year != null
        ? <int>[widget.year!]
        : (_dateToX.keys.map((String k) => int.parse(k.split('-')[0])).toSet().toList()..sort());

    for (final int year in years) {
      for (int m = 1; m <= 12; m++) {
        DateTime end = DateTime(year, m + 1, 0); // 月末

        if (year == today.year && m == today.month) {
          end = today;
        }

        // 月初・月末の日付文字列で _dateToX から x を引く
        final String startKey = '$year-${m.toString().padLeft(2, '0')}-01';
        final String endKey =
            '${end.year}-${end.month.toString().padLeft(2, '0')}-${end.day.toString().padLeft(2, '0')}';

        final int? sX = _dateToX[startKey];
        final int? eX = _dateToX[endKey];

        if (sX == null || eX == null) {
          continue;
        }
        if (sX >= eX) {
          continue;
        }

        final int sI = sX - 1;
        final int eI = eX - 1;

        if (sI < 0 || sI >= _flspots.length) {
          continue;
        }
        if (eI < 0 || eI >= _flspots.length) {
          continue;
        }

        result.add(
          LineChartBarData(
            spots: <FlSpot>[_flspots[sI], _flspots[eI]],
            color: Colors.white.withOpacity(0.20),
            // barWidth: 10,
            barWidth: 10.0 / _currentScale,
            dotData: const FlDotData(show: false),
            isStrokeCapRound: true,
            belowBarData: BarAreaData(),
          ),
        );
      }
    }

    return result;
  }
}
