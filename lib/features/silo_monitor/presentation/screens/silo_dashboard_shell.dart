import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ambient_glow_scaffold.dart';
import '../providers/silo_monitor_providers.dart';
import '../widgets/hero_3d_silo_card.dart';
import '../widgets/live_telemetry_chart_card.dart';
import '../widgets/page_dot_indicator.dart';
import '../widgets/silo_selector_carousel.dart';
import '../widgets/spoilage_risk_banner.dart';
import '../widgets/telemetry_metric_cards_row.dart';
import '../widgets/threshold_alarm_card.dart';
import '../widgets/top_app_bar_header.dart';
import '../widgets/voice_summary_cta_button.dart';

/// Root 2-page horizontal side-scrollable dashboard shell for SiloSense.
class SiloDashboardShell extends ConsumerStatefulWidget {
  const SiloDashboardShell({
    super.key,
    this.enable3dModelViewer = true,
  });

  final bool enable3dModelViewer;

  @override
  ConsumerState<SiloDashboardShell> createState() => _SiloDashboardShellState();
}

class _SiloDashboardShellState extends ConsumerState<SiloDashboardShell> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToPage(int index) {
    ref.read(siloDashboardProvider.notifier).setPageIndex(index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboardState = ref.watch(siloDashboardProvider);
    final spoilageAssessment = ref.watch(activeSpoilageAssessmentProvider);
    final notifier = ref.read(siloDashboardProvider.notifier);
    final activeSilo = dashboardState.activeSilo;

    return AmbientGlowScaffold(
      child: Column(
        children: [
          TopAppBarHeader(
            currentPageIndex: dashboardState.currentPageIndex,
            activeSiloLabel: activeSilo.siloNumberLabel,
            isLiveConnected: dashboardState.isLiveEsp32Connected,
          ),
          PageDotIndicator(
            currentPageIndex: dashboardState.currentPageIndex,
            onPageSelected: _animateToPage,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: notifier.setPageIndex,
              children: [
                // PAGE 1: Live Silo Carousel, 3D GLB Silo & Telemetry Overview
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxHeight < 500) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(top: 6, bottom: 14),
                        child: Column(
                          children: [
                            SiloSelectorCarousel(
                              silos: dashboardState.silos,
                              selectedIndex: dashboardState.selectedSiloIndex,
                              isPrimaryLive:
                                  dashboardState.isLiveEsp32Connected,
                              onSelectSilo: notifier.selectSilo,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 280,
                              child: Hero3dSiloCard(
                                silo: activeSilo,
                                enable3dModelViewer: widget.enable3dModelViewer,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TelemetryMetricCardsRow(silo: activeSilo),
                          ],
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 14),
                      child: Column(
                        children: [
                          SiloSelectorCarousel(
                            silos: dashboardState.silos,
                            selectedIndex: dashboardState.selectedSiloIndex,
                            isPrimaryLive: dashboardState.isLiveEsp32Connected,
                            onSelectSilo: notifier.selectSilo,
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: Hero3dSiloCard(
                              silo: activeSilo,
                              enable3dModelViewer: widget.enable3dModelViewer,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TelemetryMetricCardsRow(silo: activeSilo),
                        ],
                      ),
                    );
                  },
                ),

                // PAGE 2: Spoilage Analytics, Live Trends & Phone Threshold Alarm
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxHeight < 560) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(top: 6, bottom: 14),
                        child: Column(
                          children: [
                            SpoilageRiskBanner(assessment: spoilageAssessment),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 210,
                              child: LiveTelemetryChartCard(
                                history: dashboardState.activeHistory,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ThresholdAlarmCard(
                              selectedTargetSiloId:
                                  dashboardState.alarmTargetSiloId,
                              isAlarmArmed: dashboardState.isAlarmArmed,
                              isAlertSent: dashboardState.isAlertSent,
                              maxTemperatureLimit:
                                  dashboardState.maxTemperatureLimit,
                              maxHumidityLimit: dashboardState.maxHumidityLimit,
                              onTargetSiloChanged:
                                  notifier.selectAlarmTargetSilo,
                              onToggleArmed: notifier.toggleAlarmArmed,
                              onTemperatureLimitChanged:
                                  notifier.updateMaxTemperatureLimit,
                              onHumidityLimitChanged: (val) =>
                                  notifier.updateMaxHumidityLimit(
                                val,
                                immediateSync: true,
                              ),
                            ),
                            const SizedBox(height: 12),
                            VoiceSummaryCtaButton(
                              isSpeaking: dashboardState.isSpeaking,
                              onPressed: notifier.toggleVoiceSummary,
                            ),
                          ],
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 14),
                      child: Column(
                        children: [
                          SpoilageRiskBanner(assessment: spoilageAssessment),
                          const SizedBox(height: 12),
                          Expanded(
                            child: LiveTelemetryChartCard(
                              history: dashboardState.activeHistory,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ThresholdAlarmCard(
                            selectedTargetSiloId:
                                dashboardState.alarmTargetSiloId,
                            isAlarmArmed: dashboardState.isAlarmArmed,
                            isAlertSent: dashboardState.isAlertSent,
                            maxTemperatureLimit:
                                dashboardState.maxTemperatureLimit,
                            maxHumidityLimit: dashboardState.maxHumidityLimit,
                            onTargetSiloChanged: notifier.selectAlarmTargetSilo,
                            onToggleArmed: notifier.toggleAlarmArmed,
                            onTemperatureLimitChanged:
                                notifier.updateMaxTemperatureLimit,
                            onHumidityLimitChanged: (val) =>
                                notifier.updateMaxHumidityLimit(
                              val,
                              immediateSync: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          VoiceSummaryCtaButton(
                            isSpeaking: dashboardState.isSpeaking,
                            onPressed: notifier.toggleVoiceSummary,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
